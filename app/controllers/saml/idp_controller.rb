# frozen_string_literal: true

module Saml
  class IdpController < ApplicationController
    protect_from_forgery

    attr_reader :saml_request

    before_action :require_saml_request, only: [ :new, :create, :logout ]
    allow_unauthenticated_access

    def new
      @metadata = SamlMetadatum.find_by entity_id: saml_request&.issuer_entity_id

      return unless @metadata
      saml_request.metadata = @metadata
      saml_request.validate!
    end

    def create
      if params[:commit] == "Cancel"
        @saml_response = idp_make_saml_failure_response error: "Request cancelled by user"
        render template: "saml/idp/saml_post", layout: false
        return
      end
      unless user_params[:username].blank? && user_params[:password].blank?
        person = idp_authenticate(user_params[:username], user_params[:password])
        if person.nil?
          @saml_idp_fail_msg = "Incorrect username or password."
        else
          user_session = person.user_sessions.create!
          session[:session_id] = user_session.id
          @saml_response = idp_make_saml_response(person)
          render template: "saml/idp/saml_post", layout: false
          return
        end
      end
      render template: "saml/idp/new"
    end

    def logout
      idp_logout
      @saml_response = idp_make_saml_response(nil)
      render template: "saml/idp/saml_post", layout: false, locals: { saml_acs_url: saml_request.logout_url || "http://localhost:5000/saml/sp/logins/slo" }
    end

    def attributes
      @saml_request = decode_request params[:SAMLRequest]
      @saml_request.valid?
      # TODO: Implement AttributeAuthorityService
    end

    def idp_logout
      user = User.find_by(name_id: saml_request.name_id)
      # user.logout
    end
    private :idp_logout

    def idp_authenticate(username, password)
      user = User.find_by(username: username)
      user && user.authenticate(password) ? user : nil
    end
    protected :idp_authenticate

    def idp_make_saml_response(person)
      # NOTE encryption is optional
      encode_response person, encryption: {
        cert: saml_request.service_provider.cert,
        block_encryption: "aes256-cbc",
        key_transport: "rsa-oaep-mgf1p"
      }
    end
    protected :idp_make_saml_response

    def idp_make_saml_failure_response(error: "Something went wrong")
      # NOTE encryption is optional
      encode_failure_response idp_entity_id: "SamlIdp.config.entity_id",
                              error:,
                              saml_request_id: saml_request&.id,
                              destination: service_provider.assertion_consumer_service_url
    end
    protected :idp_make_saml_failure_response

    private

      def service_provider
        @service_provider ||= SamlMetadatum.find_by! entity_id: saml_request&.issuer_entity_id
      end
      helper_method :service_provider

      def user_params
        params.fetch(:user, {}).permit(:username, :password)
      end

      def user_session
        @user_session ||= UserSession.find_by(id: session[:session_id])
      end

      def current_user
        @current_user ||= user_session&.user
      end

      protected def validate_saml_request(raw_saml_request = params[:SAMLRequest])
        decode_request(raw_saml_request)
        return true if valid_saml_request?

        false
      end

      def encode_failure_response(idp_entity_id:, error:, saml_request_id: nil, destination:)
        response_id = "_#{SecureRandom.uuid}"
        res = Saml::Response.new(
          id: response_id,
          issuer: NameId.new(value: idp_entity_id),
          in_response_to: saml_request_id,
          destination:,
          issue_instant: Time.current.utc,
          signature: Dsig::Signature.prepare_for_signing(response_id)
        )
        res.status = Saml::Status.new(
          status_code: StatusCode.new(
            value: StatusCode::RESPONDER,
            status_code: StatusCode.new(value: StatusCode::AUTHN_FAILED)
          ),
          status_message: error
        )

        unsigned_xml = res.to_xml

        # TODO: Use key from config
        secret_key = <<PRIVATE_KEY
-----BEGIN ENCRYPTED PRIVATE KEY-----
MIICxjBABgkqhkiG9w0BBQ0wMzAbBgkqhkiG9w0BBQwwDgQI6vkC3VAhWNgCAggA
MBQGCCqGSIb3DQMHBAj/WQPqWauSpwSCAoADIhBhKM9xHZpyR8ZWQZZOJk7HQjx/
6NV5qETOvwEljEagjg5PvTMBEq4BWowGWzEQpk8x4oMwJmeGzf1VITU4bd2cAtP6
Nri5Wj6SgyLm7eQTiThTldwF/tYcQ37CHS1rTBo96IXGVRyamdtP9t6hXQEFDmPj
P34V3OFS01O1cJur2/DHjV9g6KjQl3A/RlBoK04SinClecAxaFkbhvhg73Qvrss4
ITfrj4F/ECIBBS0mNvBkJWQQaielqHU02pG3d4eLpIs8TXBKd2/FDC26xYX3foyf
/3U0BgTHVG5IHpEvn1T8kvM7oogkeLenblCFAd6DdRXeGncQJe00CiTLlQ3RSoYF
XEXEd4FzINkwHH9lw4JAQVgSnpKppWDmxatMifTbiHhnRESP2lNOqm8RqKWBgl6i
h8lUg0q3/dIHuWZx30BWYSNWBsajz7zFJnEKW+URWNSL1EFh88wKn+LbazNDIQKo
Dt6MS4AVPzR5QTpGRxgLp9zmfjFLnGywuc+5wKFlMPqtSYCb9qQExkjb3EoqxW0x
vF55rAVS9I6Nt7WeCqflR4JPY6zIxOeGwjibP+xAH30VgZaOLXTEzBAwCM504h9W
SPmlY37fxbRcTaxJhqvwWdJvp7lUzPSKOlR0ZK63ygLToH2fcqVsw93M9JEWodLL
WuLPhHbq2xx6e412v8vsY1pGisq3Kxww3gCE2bja9eyXWef9vxjV+eZk2/g/QZY2
pnOJmUVJgKvGQscTcgAjIzwanIWO30di+9UoRJSYcyOTypz2kFIUq2m7E68kgKlu
RCKiK7RiS7Nb+NerUoYBZuZwRcoSLCG8460TViO0y/UoTbgbIXJuk/Yk
-----END ENCRYPTED PRIVATE KEY-----
PRIVATE_KEY

        signed_xml = if true # sign_response?
                       sd = Xmldsig::SignedDocument.new(unsigned_xml)
                       sd.sign(OpenSSL::PKey.read secret_key, "curse you perry the platypus")
        else
                       unsigned_xml
        end

        Base64.strict_encode64(signed_xml)
      end

      def require_saml_request
        @saml_request = Request.parse(params.require(:SAMLRequest))
      rescue Errors::SchemaError => e
        @saml_idp_fail_msg = e.message
      end
  end
end
