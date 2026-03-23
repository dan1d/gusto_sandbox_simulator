# frozen_string_literal: true

module GustoSandboxSimulator
  module Services
    # Base service for all Gusto API interactions.
    # Provides HTTP client, logging, idempotency, and audit logging.
    class BaseService
      attr_reader :config, :logger

      def initialize(config: nil)
        @config = config || GustoSandboxSimulator.configuration
        @config.validate!
        @logger = @config.logger
      end

      protected

      # Make HTTP request to Gusto API
      #
      # @param method [Symbol] HTTP method (:get, :post, :put, :delete)
      # @param path [String] API endpoint path (e.g. "companies/{uuid}/employees")
      # @param payload [Hash, nil] Request body for POST/PUT
      # @param params [Hash, nil] Query parameters
      # @param resource_type [String, nil] Logical resource (e.g. "Employee")
      # @param resource_id [String, nil] Gusto resource UUID
      # @return [Hash, Array, nil] Parsed JSON response
      def request(method, path, payload: nil, params: nil, resource_type: nil, resource_id: nil)
        url = build_url(path, params)

        log_request(method, url, payload)
        start_time = Time.now

        response = execute_request(method, url, payload)

        duration_ms = ((Time.now - start_time) * 1000).round
        log_response(response, duration_ms)

        parsed = parse_response(response)

        audit_api_request(
          http_method: method.to_s.upcase,
          url: url,
          request_payload: payload,
          response_status: response.code,
          response_payload: parsed,
          duration_ms: duration_ms,
          resource_type: resource_type,
          resource_id: resource_id,
        )

        parsed
      rescue RestClient::ExceptionWithResponse => e
        duration_ms = ((Time.now - start_time) * 1000).round if start_time

        audit_api_request(
          http_method: method.to_s.upcase,
          url: url,
          request_payload: payload,
          response_status: e.http_code,
          response_payload: begin
            JSON.parse(e.response.body)
          rescue StandardError
            nil
          end,
          duration_ms: duration_ms,
          error_message: "HTTP #{e.http_code}: #{e.message}",
          resource_type: resource_type,
          resource_id: resource_id,
        )

        handle_api_error(e)
      rescue StandardError => e
        duration_ms = ((Time.now - start_time) * 1000).round if start_time

        audit_api_request(
          http_method: method.to_s.upcase,
          url: url,
          request_payload: payload,
          duration_ms: duration_ms,
          error_message: e.message,
          resource_type: resource_type,
          resource_id: resource_id,
        )

        logger.error "Request failed: #{e.message}"
        raise ApiError, e.message
      end

      # Build endpoint path for Gusto v1 API
      #
      # @param path [String] Relative path (e.g. "companies/{uuid}/employees")
      # @return [String] Full endpoint path
      def endpoint(path)
        "v1/#{path}"
      end

      private

      def headers
        {
          "Authorization" => "Bearer #{config.access_token}",
          "Content-Type" => "application/json",
          "Accept" => "application/json",
          "X-Gusto-API-Version" => config.api_version,
        }
      end

      def build_url(path, params = nil)
        base = path.start_with?("http") ? path : "#{config.environment}v1/#{path}"
        return base unless params&.any?

        uri = URI(base)
        uri.query = URI.encode_www_form(params)
        uri.to_s
      end

      def execute_request(method, url, payload)
        case method
        when :get    then RestClient.get(url, headers)
        when :post   then RestClient.post(url, payload&.to_json, headers)
        when :put    then RestClient.put(url, payload&.to_json, headers)
        when :delete then RestClient.delete(url, headers)
        else raise ArgumentError, "Unsupported HTTP method: #{method}"
        end
      end

      def parse_response(response)
        return nil if response.body.nil? || response.body.empty?

        JSON.parse(response.body)
      rescue JSON::ParserError => e
        logger.error "Failed to parse response: #{e.message}"
        raise ApiError, "Invalid JSON response"
      end

      def handle_api_error(error)
        unless error.response
          logger.error "API Error: #{error.message}"
          raise ApiError, error.message
        end

        body = begin
          JSON.parse(error.response.body)
        rescue StandardError
          { "message" => error.response.body }
        end

        message = body["message"] || body.to_s
        logger.error "API Error (#{error.http_code}): #{body}"
        raise ApiError, "HTTP #{error.http_code}: #{message}"
      end

      def log_request(method, url, payload)
        logger.debug "-> #{method.to_s.upcase} #{url}"
        logger.debug "  Payload: #{payload.inspect}" if payload
      end

      def log_response(response, duration_ms)
        logger.debug "<- #{response.code} (#{duration_ms}ms)"
      end

      # Persist an API request record for audit trail.
      # Silently no-ops when DB is not connected.
      def audit_api_request(http_method:, url:, request_payload: nil, response_status: nil, response_payload: nil,
                            duration_ms: nil, error_message: nil, resource_type: nil, resource_id: nil)
        return unless Database.connected?

        attrs = {
          http_method: http_method,
          url: url,
          request_payload: request_payload || {},
          response_payload: response_payload || {},
          response_status: response_status,
          duration_ms: duration_ms,
          error_message: error_message,
          resource_type: resource_type,
          resource_id: resource_id,
        }

        attrs[:gusto_company_uuid] = config.company_uuid if config&.company_uuid.present?

        Models::ApiRequest.create!(attrs)
      rescue StandardError => e
        logger.debug "Audit logging failed: #{e.message}"
      end

      # Execute a block with API error fallback
      def with_api_fallback(fallback: nil, log_level: :debug)
        yield
      rescue ApiError => e
        logger.send(log_level, "API error (using fallback): #{e.message}")
        fallback
      rescue StandardError => e
        logger.send(log_level, "Error (using fallback): #{e.message}")
        fallback
      end
    end
  end
end
