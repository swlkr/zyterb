require 'net/http'
require 'uri'
require 'json'
require 'base64'
require 'zlib'
require 'stringio'

module Zyterb
  class Client
    API_URL = "https://api.zyte.com/v1/extract".freeze
    
    # List of known Zyte AI extraction fields
    AI_FIELDS = [
      :article, :articleList, :articleNavigation,
      :product, :productList, :productNavigation,
      :jobPosting, :jobPostingNavigation,
      :forumThread, :pageContent, :serp
    ].freeze

    attr_reader :api_key

    def initialize(api_key: nil)
      @api_key = api_key || ENV['ZYTE_API_KEY'] || Zyterb.configuration.api_key
      raise ArgumentError, "API key is required. Set ENV['ZYTE_API_KEY'], use Zyterb.configure, or pass it to Client.new" if @api_key.nil? || @api_key.empty?
    end

    # Extract data from a URL.
    # @param url [String] The URL to extract data from.
    # @param options [Hash] Additional options for Zyte API (e.g., article: true, browserHtml: true).
    # @return [Hash] The parsed JSON response from Zyte.
    def extract(url, options = {})
      payload = { url: url }.merge(options)
      
      # Default to browserHtml if no specific extraction type is requested
      extraction_keys = [:browserHtml, :httpResponseBody, :screenshot] + AI_FIELDS
      if (payload.keys & extraction_keys).empty?
        payload[:browserHtml] = true
      end

      response = request(payload)
      parse_response(response)
    end

    # Take a screenshot of a URL.
    # @param url [String] The URL to screenshot.
    # @param format [String] 'png' (default) or 'jpeg'.
    # @param full_page [Boolean] Capture the full page or just the viewport.
    # @param options [Hash] Additional options to merge into the payload.
    # @return [String] The raw binary image data.
    def screenshot(url, format: 'png', full_page: false, options: {})
      payload = {
        url: url,
        screenshot: true,
        screenshotOptions: { format: format, fullPage: full_page }
      }.merge(options)
      
      response = request(payload)
      parsed = parse_response(response)
      
      if parsed['screenshot']
        Base64.decode64(parsed['screenshot'])
      else
        raise Error, "No screenshot returned from Zyte API"
      end
    end

    private

    def request(payload)
      uri = URI.parse(API_URL)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.read_timeout = 180
      http.open_timeout = 180

      req = Net::HTTP::Post.new(uri.request_uri)
      req.basic_auth(@api_key, "")
      req['Content-Type'] = 'application/json'
      req['Accept-Encoding'] = 'gzip, deflate'
      req.body = JSON.generate(payload)

      http.request(req)
    end

    def parse_response(response)
      body = response.body
      
      if response['Content-Encoding'] == 'gzip' && body && !body.empty?
        begin
          body = Zlib::GzipReader.new(StringIO.new(body)).read
        rescue Zlib::Error, Zlib::GzipFile::Error
          # If decompression fails, we'll try to parse the raw body anyway
        end
      elsif response['Content-Encoding'] == 'deflate' && body && !body.empty?
        begin
          body = Zlib::Inflate.inflate(body)
        rescue Zlib::Error
          # If decompression fails, we'll try to parse the raw body anyway
        end
      end

      begin
        parsed = JSON.parse(body)
      rescue JSON::ParserError
        raise Error, "Invalid JSON response from Zyte API (#{response.code}): #{body.to_s[0..100]}..."
      end

      unless response.is_a?(Net::HTTPSuccess)
        error_msg = parsed['detail'] || parsed['title'] || response.message
        raise Error, "Zyte API Error (#{response.code}): #{error_msg}"
      end

      parsed
    end
  end
end
