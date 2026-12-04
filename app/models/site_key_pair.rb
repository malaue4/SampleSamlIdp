class SiteKeyPair < ApplicationRecord
  belongs_to :site, inverse_of: :site_key_pairs

  enum :use, {
    signing: "signing",
    encryption: "encryption",
  }, validate: true

  normalizes :private_key, :certificate, with: :strip.to_proc

  validates :private_key, :certificate, presence: true
  validate :private_key_is_valid_pem, if: :private_key?
  validate :certificate_is_valid_pem, if: :certificate?
  validate :certificate_matches_private_key

  private

  def private_key_is_valid_pem
    @parsed_private_key = parse_private_key(private_key)
    return if @parsed_private_key

    errors.add(:private_key, :invalid, message: "must be a valid unencrypted private key PEM")
  end

  def certificate_is_valid_pem
    @parsed_certificate = parse_certificate(certificate)
    return if @parsed_certificate

    errors.add(:certificate, :invalid, message: "must be a valid certificate PEM")
  end

  def certificate_matches_private_key
    return unless @parsed_certificate && @parsed_private_key

    return if @parsed_certificate.check_private_key(@parsed_private_key)

    errors.add(:certificate, :invalid, message: "must match the private key")
  rescue StandardError
    errors.add(:certificate, :invalid, message: "must match the private key")
  end

  def parse_private_key(pem)
    return unless pem.match?(/\A-----BEGIN [A-Z0-9 ]+-----/)

    key = OpenSSL::PKey.read(pem, "")
    key if key.private?
  rescue StandardError
    nil
  end

  def parse_certificate(pem)
    return unless pem.match?(/\A-----BEGIN [A-Z0-9 ]+-----/)

    OpenSSL::X509::Certificate.new(pem)
  rescue StandardError
    nil
  end
end
