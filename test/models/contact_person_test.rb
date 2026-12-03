require "test_helper"

describe ContactPerson do
  let(:contact_person) do
    organization.contact_people.build(attributes)
  end

  let(:organization) { organizations(:one) }

  let(:attributes) do
    {
      organization:,
      contact_type: "technical",
      given_name: "given_name",
      sur_name: "sur_name",
      email_addresses: [ "example@example.org" ],
      telephone_numbers: [ "0987654321" ]
    }
  end

  it "validates the presence of phone numbers" do
    contact_person.telephone_numbers = [ "" ]
    assert(contact_person.invalid?)
    value(contact_person.errors.details[:telephone_numbers]).must_include({ error: :blank })
  end

  it "handles space separated numbers" do
    contact_person.telephone_numbers = [ "1 2" ]
    assert(contact_person.valid?)
    value(contact_person.telephone_numbers).must_equal %w[1 2]
  end

  it "validates the presence of emails" do
    contact_person.email_addresses = [ "" ]
    assert(contact_person.invalid?)
    value(contact_person.errors.details[:email_addresses]).must_include({ error: :blank })
  end

  it "barebone validates the format of emails" do
    contact_person.email_addresses = %w[no-at too@many@ats just@right]
    assert(contact_person.invalid?)
    value(contact_person.errors.details[:email_addresses]).must_include({ error: :invalid, value: "no-at" })
    value(contact_person.errors.details[:email_addresses]).must_include({ error: :invalid, value: "too@many@ats" })
    refute_includes(contact_person.errors.details[:email_addresses], { error: :invalid, value: "just@right" })
  end

  it "handles space separated emails" do
    contact_person.email_addresses = [ "a@a b@b" ]
    assert(contact_person.valid?, contact_person.errors.details)
    value(contact_person.email_addresses).must_equal %w[a@a b@b]
  end
end
