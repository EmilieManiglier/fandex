# frozen_string_literal: true

# Log formatter to output JSON
class JsonLogFormatter < Logger::Formatter
  SENSITIVE_KEYWORDS = ['password', 'secret', 'token'].freeze

  def call(severity, time, progname, msg)
    obfuscated_msg = obfuscate_sensitive_info(msg2str(msg))
    json = { time: time.utc, progname: progname, severity: severity,
             message: msg2str(obfuscated_msg) }.compact_blank.to_json

    "#{json}\n"
  end

  private

  def obfuscate_sensitive_info(msg)
    msg.gsub(/((#{SENSITIVE_KEYWORDS.join('|')})\s*:\s*)\S+/i, '\1[OBFUSCATED]')
  end
end
