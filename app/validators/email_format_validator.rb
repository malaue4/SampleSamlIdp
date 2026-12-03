# frozen_string_literal: true

class EmailFormatValidator < ActiveModel::EachValidator
  EMAIL_REGEX = /\A[^@\s]+@[^@\s]+\z/

  def validate_each(record, attribute, value)
    Array(value).each do |email|
      record.errors.add(attribute, :invalid, value: email) unless EMAIL_REGEX.match?(email)
    end
  end
end
