import argparse
import html
import json
import re
from pathlib import Path
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit

SENSITIVE = re.compile(r'authorization|cookie|password|secret|token|api[-_]?key|credential', re.I)


def redact(value):
    if isinstance(value, dict):
        return {k: '[REDACTED]' if SENSITIVE.search(k) else redact(v) for k, v in value.items()}
    if isinstance(value, list):
        return [redact(v) for v in value]
    return value


def text(value):
    if value is None:
        return '(absent)'
    return json.dumps(redact(value), indent=2, ensure_ascii=False) if isinstance(value, (dict, list)) else str(value)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('input', help='JSON containing already sanitized observed transactions')
    parser.add_argument('output', help='HTML report path')
    args = parser.parse_args()
    data = json.loads(Path(args.input).read_text(encoding='utf-8'))
    if not isinstance(data, list) or not data:
        parser.error('input must be a nonempty array of transactions')
    sections = []
    for row in data:
        request, response = row['request'], row['response']
        parts = urlsplit(request['url'])
        if parts.username or parts.password:
            parser.error('remove URL credentials')
        url = urlunsplit((parts.scheme, parts.netloc, parts.path,
                          urlencode([(k, '[REDACTED]' if SENSITIVE.search(k) else v)
                                     for k, v in parse_qsl(parts.query, keep_blank_values=True)]),
                          parts.fragment))
        fields = [('Request headers', request.get('headers')),
                  ('Request body', request.get('body')),
                  ('Response headers', response.get('headers')),
                  ('Response body', response.get('body')),
                  ('Assertion', row['assertion'])]
        blocks = ''.join('<h3>' + html.escape(label) + '</h3><pre>' +
                         html.escape(text(value)) + '</pre>' for label, value in fields)
        title = html.escape(str(row['name']))
        sections.append('<section><h2>' + title + '</h2><p><strong>' +
                        html.escape(str(request['method'])) + '</strong> ' + html.escape(url) +
                        ' · HTTP ' + html.escape(str(response['status'])) + '</p>' + blocks + '</section>')
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text('<!doctype html><html lang="en"><meta charset="utf-8">'
                      '<meta name="viewport" content="width=device-width"><title>API evidence</title>'
                      '<style>body{font:16px system-ui;max-width:960px;margin:2rem auto;padding:0 1rem;color:#172033}'
                      'section{border:1px solid #ccd4e0;border-radius:8px;padding:1rem;margin:1rem 0}'
                      'pre{white-space:pre-wrap;overflow-wrap:anywhere;background:#f2f5f9;padding:1rem}'
                      'h3{font-size:1rem}p{overflow-wrap:anywhere}</style><h1>API evidence</h1>' +
                      ''.join(sections) + '</html>', encoding='utf-8')


if __name__ == '__main__':
    main()
