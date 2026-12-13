FactoryBot.define do
  factory :account do
    sequence(:email_address) { |n| "person#{n}@example.com" }
    password { "correct horse battery" }
    role { "viewer" }

    trait :admin do
      role { "admin" }
    end
  end
end
