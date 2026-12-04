require "test_helper"

describe SiteKeyPair do
  before do
    @private_key = OpenSSL::PKey::RSA.generate(2048)
    @certificate = certificate_for(@private_key)
  end

  it "accepts a valid certificate and matching private key" do
    pair = key_pair

    assert pair.valid?, pair.errors.full_messages.inspect
  end

  it "requires a private key and certificate" do
    pair = key_pair(private_key: " ", certificate: "")

    assert_not pair.valid?
    assert_includes pair.errors.details[:private_key].map { |error| error[:error] }, :blank
    assert_includes pair.errors.details[:certificate].map { |error| error[:error] }, :blank
  end

  it "rejects malformed key and certificate PEM" do
    pair = key_pair(private_key: "not a key", certificate: "not a certificate")

    assert_not pair.valid?
    assert_includes pair.errors.details[:private_key].map { |error| error[:error] }, :invalid
    assert_includes pair.errors.details[:certificate].map { |error| error[:error] }, :invalid
  end

  it "rejects a public key in the private key field" do
    pair = key_pair(private_key: @private_key.public_key.to_pem)

    assert_not pair.valid?
    assert_includes pair.errors.details[:private_key].map { |error| error[:error] }, :invalid
  end

  it "rejects a passphrase-protected private key" do
    encrypted_key = @private_key.to_pem(OpenSSL::Cipher.new("aes-256-cbc"), "secret")
    pair = key_pair(private_key: encrypted_key)

    assert_not pair.valid?
    assert_includes pair.errors.details[:private_key].map { |error| error[:error] }, :invalid
  end

  it "rejects DER input without a PEM header" do
    pair = key_pair(private_key: @private_key.to_der, certificate: @certificate.to_der)

    assert_not pair.valid?
    assert_includes pair.errors.details[:private_key].map { |error| error[:error] }, :invalid
    assert_includes pair.errors.details[:certificate].map { |error| error[:error] }, :invalid
  end

  it "rejects a certificate that does not match the private key" do
    other_key = OpenSSL::PKey::RSA.generate(2048)
    pair = key_pair(private_key: other_key.to_pem)

    assert_not pair.valid?
    assert_includes pair.errors.details[:certificate].map { |error| error[:error] }, :invalid
  end

  it "does not add a key mismatch error when parsing fails" do
    pair = key_pair(private_key: "not a key", certificate: "not a certificate")

    assert_not pair.valid?
    assert_equal [ :invalid ], pair.errors.details[:private_key].map { |error| error[:error] }
    assert_equal [ :invalid ], pair.errors.details[:certificate].map { |error| error[:error] }
  end

  it "strips surrounding whitespace from PEM values" do
    private_key = " \n#{@private_key.to_pem}\n "
    certificate = " \n#{@certificate.to_pem}\n "
    pair = key_pair(private_key:, certificate:)

    assert pair.valid?, pair.errors.full_messages.inspect
    assert_equal @private_key.to_pem.strip, pair.private_key
    assert_equal @certificate.to_pem.strip, pair.certificate
  end

  def key_pair(private_key: @private_key.to_pem, certificate: @certificate.to_pem)
    SiteKeyPair.new(
      site: Site.new(entity_id: "https://idp.example.test"),
      use: "signing",
      private_key:,
      certificate:
    )
  end

  def certificate_for(key)
    OpenSSL::X509::Certificate.new.tap do |certificate|
      certificate.version = 2
      certificate.serial = 1
      certificate.subject = OpenSSL::X509::Name.parse("/CN=example.test")
      certificate.issuer = certificate.subject
      certificate.public_key = key.public_key
      certificate.not_before = Time.now
      certificate.not_after = 1.year.from_now
      certificate.sign(key, OpenSSL::Digest::SHA256.new)
    end
  end
end
