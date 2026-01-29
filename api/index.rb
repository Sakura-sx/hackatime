# frozen_string_literal: true

# Vercel Serverless Function handler for Rails
# This bootstraps the Rails application and routes requests through Rack

require 'bundler/setup'
require 'stringio'

# Set environment
ENV['RAILS_ENV'] ||= 'production'
ENV['RAILS_LOG_TO_STDOUT'] ||= 'true'

# Load Rails application
require_relative '../config/environment'

Handler = Proc.new do |req, res|
  begin
    # Build a Rack-compatible environment
    path = req.path || '/'
    query = req.query || ''
    host = req.headers['host'] || 'localhost'
    host_parts = host.split(':')
    
    env = {
      'REQUEST_METHOD' => req.method.to_s.upcase,
      'SCRIPT_NAME' => '',
      'PATH_INFO' => path,
      'QUERY_STRING' => query,
      'SERVER_NAME' => host_parts.first,
      'SERVER_PORT' => host_parts.last || '443',
      'SERVER_PROTOCOL' => 'HTTP/1.1',
      'HTTP_HOST' => host,
      'HTTPS' => 'on',
      'rack.version' => Rack::VERSION,
      'rack.url_scheme' => 'https',
      'rack.input' => StringIO.new(req.body || ''),
      'rack.errors' => $stderr,
      'rack.multithread' => false,
      'rack.multiprocess' => false,
      'rack.run_once' => true,
      'rack.hijack?' => false
    }

    # Add HTTP headers from request
    if req.headers.respond_to?(:each)
      req.headers.each do |key, value|
        next if key.nil? || value.nil?
        next if key.to_s.start_with?('rack.')
        
        http_key = "HTTP_#{key.to_s.upcase.tr('-', '_')}"
        env[http_key] = value.to_s
      end
    end

    # Handle Content-Type and Content-Length specially (not prefixed with HTTP_)
    env['CONTENT_TYPE'] = req.headers['content-type'].to_s if req.headers['content-type']
    env['CONTENT_LENGTH'] = req.headers['content-length'].to_s if req.headers['content-length']

    # Remove duplicates
    env.delete('HTTP_CONTENT_TYPE')
    env.delete('HTTP_CONTENT_LENGTH')

    # Call the Rails application
    status, headers, body = Rails.application.call(env)

    # Set response status
    res.status = status.to_i

    # Set response headers
    headers.each do |key, value|
      # Skip special Rack headers
      next if key.to_s.start_with?('rack.')
      next if key.to_s.downcase == 'transfer-encoding'
      
      # Handle multi-value headers
      if value.respond_to?(:each)
        value.each { |v| res[key] = v.to_s }
      else
        res[key] = value.to_s
      end
    end

    # Build response body
    response_body = []
    body.each { |part| response_body << part.to_s }
    body.close if body.respond_to?(:close)

    res.body = response_body.join
  rescue => e
    # Log the error
    $stderr.puts "Rails Error: #{e.class}: #{e.message}"
    $stderr.puts e.backtrace.first(20).join("\n")
    
    # Return 500 error
    res.status = 500
    res['Content-Type'] = 'text/html; charset=utf-8'
    res.body = <<~HTML
      <!DOCTYPE html>
      <html>
        <head><title>Internal Server Error</title></head>
        <body>
          <h1>500 Internal Server Error</h1>
          <p>Something went wrong. Please try again later.</p>
        </body>
      </html>
    HTML
  end
end
