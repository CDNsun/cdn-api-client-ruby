# frozen_string_literal: true

require "json"
require "net/http"
require "timeout"

module CDNsun
  class ApiError < StandardError
    attr_reader :status, :body

    def initialize(status, body)
      @status = status
      @body = body
      message = body["message"] if body.is_a?(Hash)
      super(message.is_a?(String) ? message : "CDNsun API error")
    end
  end

  class CdnApiClient
    def initialize(username, password)
      unless username.is_a?(String) && !username.empty? && !username.include?(":") &&
             password.is_a?(String) && !password.empty?
        raise ArgumentError, "invalid CDNsun API credentials"
      end

      @username = username.dup
      @password = password.dup
    end

    alias inspect to_s

    def get(path, data = nil)
      request(Net::HTTP::Get, path, data)
    end

    def post(path, data = nil)
      request(Net::HTTP::Post, path, data)
    end

    def put(path, data = nil)
      request(Net::HTTP::Put, path, data)
    end

    def delete(path, data = nil)
      request(Net::HTTP::Delete, path, data)
    end

    private

    def query(data)
      raise ArgumentError, "expected a hash of query parameters" unless data.is_a?(Hash)

      pairs = []
      data.each do |key, value|
        unless key.is_a?(String) || key.is_a?(Symbol)
          raise ArgumentError, "expected a string or symbol query parameter name"
        end

        list = value.is_a?(Array)
        (list ? value : [value]).each do |item|
          unless item.is_a?(String) || item.is_a?(Integer) || (item.is_a?(Float) && item.finite?) ||
                 item == true || item == false
            raise ArgumentError, "expected a string, number or boolean query parameter"
          end
          pairs << [list ? "#{key}[]" : key, item]
        end
      end
      URI.encode_www_form(pairs) unless pairs.empty?
    end

    def request(method, path, data)
      unless path.is_a?(String) && path.match?(%r{\A[a-zA-Z0-9_-]+(?:/[a-zA-Z0-9_-]+)*\z})
        raise ArgumentError, "expected a relative CDNsun API path"
      end

      uri = URI("https://cdnsun.com/api/#{path}")
      uri.query = query(data) if method == Net::HTTP::Get && !data.nil?
      req = method.new(uri)
      req.basic_auth(@username, @password)
      req["Accept"] = "application/json"
      req["Content-Type"] = "application/json"
      req.body = JSON.generate(data) unless method == Net::HTTP::Get || data.nil?

      response = Timeout.timeout(30) do
        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") do |http|
          http.request(req)
        end
      end
      decode(response.code.to_i, response.body)
    end

    def decode(status, raw)
      return nil if status == 204

      text = raw.to_s.force_encoding(Encoding::UTF_8)
      raise JSON::ParserError, "invalid UTF-8 in CDNsun response" unless text.valid_encoding?

      body = JSON.parse(text)
      raise ApiError.new(status, body) unless status.between?(200, 299)

      if body.is_a?(Hash)
        code = body["response_code"]
        if body["status"] == "error" || (code.is_a?(Numeric) && code >= 400)
          raise ApiError.new(status, body)
        end
      end
      body
    rescue JSON::ParserError
      raise if status.between?(200, 299)

      raise ApiError.new(status, nil)
    end
  end
end
