# ::User persistence records, for arranging request-spec state directly.
FactoryBot.define do
  factory :user do
    first_name { "Ada" }
    sequence(:last_name) { |n| "Person#{n}" }
    date_of_birth { Date.new(1990, 1, 1) }
  end
end
