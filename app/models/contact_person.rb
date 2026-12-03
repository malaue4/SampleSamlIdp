class ContactPerson < ApplicationRecord
  belongs_to :organization

  enum :contact_type, {
    technical: "technical",
    support: "support",
    administrative: "administrative",
    billing: "billing",
    other: "other"
  }, validate: true

  normalizes :given_name, :sur_name, with: :strip.to_proc
  normalizes :telephone_numbers, :email_addresses,
             with: ->(array) { Array.wrap(array).flat_map { |value| value.to_s.squish.split }.compact_blank }

  validates :given_name, :telephone_numbers, :email_addresses, presence: true
  validates :email_addresses, email_format: true
end
