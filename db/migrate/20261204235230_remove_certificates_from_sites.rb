class RemoveCertificatesFromSites < ActiveRecord::Migration[8.1]
  def change
    remove_columns :sites, :signing_certificates, :encryption_certificates, type: :text, array: true
  end
end
