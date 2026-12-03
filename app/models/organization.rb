class Organization < ApplicationRecord
  belongs_to :site
  has_many :contact_people

  accepts_nested_attributes_for :contact_people, allow_destroy: true
end
