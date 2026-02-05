require 'rails_helper'

RSpec.describe Counter, type: :model do
  describe 'validations' do
    it 'requires a name' do
      counter = Counter.new(count: 0)
      expect(counter).not_to be_valid
    end

    it 'requires a unique name' do
      Counter.create!(name: 'unique', count: 0)
      counter = Counter.new(name: 'unique', count: 0)
      expect(counter).not_to be_valid
    end
  end

  describe 'defaults' do
    it 'defaults count to 0' do
      counter = Counter.create!(name: 'test')
      expect(counter.count).to eq(0)
    end
  end
end
