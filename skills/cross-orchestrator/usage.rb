require 'json'
require 'fileutils'

class Usage
  attr_reader :answer, :error

  def initialize
    @answer = ''
    @counts = []
  end

  def consume(line)
    event = JSON.parse(line)
    return unless event.is_a?(Hash)
    usage = event['usage'] || {}
    case event['type']
    when 'message_end'
      message = event.fetch('message')
      return unless message['role'] == 'assistant'
      @observed = [message['provider'], message['model']].compact.join('/')
      @answer = message['content'].select { |part| part['type'] == 'text' }.map { |part| part['text'] }.join
      @error = message['errorMessage'] if message['stopReason'] == 'error'
      data = message['usage'] || {}
      add(data['input'], data['output'], data['cacheRead'], data['cacheWrite'])
    when 'step_finish'
      data = event.dig('part', 'tokens') || {}
      add(data['input'], data['output'], data.dig('cache','read'), data.dig('cache','write'))
    when 'text'
      @answer << event.dig('part', 'text').to_s
    when 'item.completed'
      @answer = event.dig('item','text') if event.dig('item','type') == 'agent_message'
    when 'turn.completed'
      add(usage['input_tokens'], usage['output_tokens'], usage['cached_input_tokens'], 0, true)
    when 'result'
      @answer = event['result'].to_s
      @error = @answer if event['is_error']
      add(usage['input_tokens'], usage['output_tokens'], usage['cache_read_input_tokens'], usage['cache_creation_input_tokens'])
    when 'error', 'turn.failed'
      @error = (event['message'] || event['error']).to_s
    else
      return unless event.key?('response') && event.key?('status')
      @answer = event['response'].to_s
      @error = event['status'] unless event['status'] == 'SUCCESS'
      add(usage['input_tokens'], usage['output_tokens'], usage['cache_read_tokens'], 0, true)
    end
  rescue JSON::ParserError
    # CLI banners are not model events.
  end

  def add(input, output, cached, written, inclusive = false)
    return unless input && output
    input += cached.to_i + written.to_i unless inclusive
    @counts << [input, cached, output]
  end

  def record
    totals = @counts.transpose.map { |values| values.sum unless values.include?(nil) }
    {observed_model: @observed, usage_records: @counts.size, input: totals[0], cached: totals[1], output: totals[2]}
  end

  def save(dir, row)
    FileUtils.mkdir_p(dir, mode: 0700)
    File.open(File.join(dir, 'usage.jsonl'), 'a', 0600) do |file|
      file.flock(File::LOCK_EX)
      file.puts JSON.generate(row.merge(record))
    end
  end
end

def summarize(label, rows)
  measured = rows.select { |row| row['input'] && row['output'] }
  totals = {}
  %w[usage_records input cached output].each do |key|
    values = measured.map { |row| row[key] }
    totals[key] = values.empty? || values.include?(nil) ? nil : values.sum
  end
  totals['uncached'] = totals['input'] - totals['cached'] if totals['cached']
  fields = totals.map { |key, value| "#{key}=#{value || 'unknown'}" }
  failures = rows.count { |row| !row['success'] }
  puts "#{label} measured=#{measured.size}/#{rows.size} failures=#{failures} #{fields.join(' ')}"
end

if __FILE__ == $PROGRAM_NAME
  rows = File.readlines(File.join(ARGV.fetch(0), 'usage.jsonl')).map { |line| JSON.parse(line) }
  rows.group_by { |row| [row['role'],row['runner'],row['model']] }.each do |route, group|
    summarize(route.join(' '), group)
  end
  summarize('Total', rows)
end
