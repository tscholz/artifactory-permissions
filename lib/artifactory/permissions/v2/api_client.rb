require "cgi"
require "json"
require "net/http"

module Artifactory
  module Permissions
    module V2
      class ApiClient
        HTTP_ERRORS = [
          EOFError,
          Errno::ECONNRESET,
          Errno::EINVAL,
          Net::HTTPBadResponse,
          Net::HTTPHeaderSyntaxError,
          Net::ProtocolError,
          Timeout::Error,
        ]

        HANDLED_ERRORS = [SocketError] + HTTP_ERRORS

        attr_reader :endpoint, :access_token

        def initialize(endpoint:, access_token:)
          @endpoint     = endpoint
          @access_token = access_token
        end

        def list_permissions
          get "/api/v2/security/permissions"
        end

        def find_permission(name:)
          get "/api/v2/security/permissions/#{url_safe name}"
        end

        def save_permission_target(permission_target)
          put "/api/v2/security/permissions/#{url_safe permission_target.name}",
              permission_target.payload
        end

        def get(path)
          perform Net::HTTP::Get.new(uri_for(path), headers)
        end

        def put(path, data)
          perform Net::HTTP::Put.new(uri_for(path), headers)
                                .tap { |request| request.body = data.to_json }
        end

        private

        def perform(request)
          handle_response send_request(request)
        rescue *handled_errors => err
          raise FatalError, err.message
        end

        # Net::HTTP takes the proxy from http_proxy and no_proxy in the environment.
        def send_request(request)
          uri = request.uri

          Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") do |http|
            http.request request
          end
        end

        # Client errors carry Artifactory's messages. Anything else unexpected,
        # server errors and redirects included, raises through Net::HTTPResponse#value.
        def handle_response(response)
          case response
          when Net::HTTPSuccess then [:ok, parsed_body(response)]
          when Net::HTTPClientError then [:error, parsed_body(response).fetch("errors")]
          else response.value
          end
        end

        def parsed_body(response)
          return if response.body.to_s.empty?

          json?(response) ? JSON.parse(response.body) : response.body
        end

        def json?(response)
          response.content_type.to_s.include? "json"
        end

        def uri_for(path)
          URI File.join(endpoint, path)
        end

        def headers
          { "Content-Type" => "application/json" }.merge auth_headers
        end

        def auth_headers
          { "Authorization" => "Bearer #{access_token}" }
        end

        def url_safe(string)
          CGI.escape string
        end

        def handled_errors
          HANDLED_ERRORS
        end
      end
    end
  end
end
