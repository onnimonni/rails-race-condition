FactoryBot.define do
  factory :counter do
    sequence(:name) { |n| "counter_#{n}" }
    count { 0 }
  end
end
