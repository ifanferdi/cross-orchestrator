require 'json'
require 'open3'

# Only consume the receipt of a completed, parent-owned launch.
receipt = JSON.parse(STDIN.read)
abort 'Missing launch receipt' unless receipt['ok']
result = receipt.fetch('result')
launch = result.fetch('launch', result)
outcome = launch.fetch('outcome')
handle = outcome.fetch('handle')
abort 'Missing launch identity' if handle.to_s.empty? || launch['operationId'].to_s.empty?
cli = ENV.fetch('ORCA_CLI_COMMAND', 'orca')

def query(cli, *args)
  output, status = Open3.capture2(cli, *args, '--json')
  data = JSON.parse(output)
  abort 'Orca status unavailable, retained tab' unless status.success? && data['ok']
  data.fetch('result')
end

def check_idle(snapshot)
  first = snapshot.call
  3.times do
    sleep 10
    abort 'Activity detected, retained tab' unless snapshot.call == first
  end
end

case outcome.fetch('kind')
when 'terminal'
  target = ['--terminal', handle]
  check_idle(lambda do
    state = query(cli, 'terminal', 'wait', *target, '--for', 'tui-idle', '--timeout-ms', '2000')
    idle = state['matched'] == true || state['idle'] == true || state['timedOut'] == false
    abort 'Idle unconfirmed' unless idle && !state['timedOut'] && state['matched'] != false
    query(cli, 'terminal', 'read', *target, '--screen')
  end)
  query(cli, 'terminal', 'close', *target)
  puts "Closed idle terminal #{handle}"
when 'structured'
  id = outcome.fetch('sessionId')
  check_idle(lambda do
    chat = query(cli, 'agent', 'read', "orca_session_id:#{id}")
    abort 'Chat still active' unless chat['state'] == 'done'
    chat.fetch('entries')
  end)
  puts "Chat #{id} idle for 30s. Manual close available in Orca."
else
  abort 'Unknown tab type'
end
