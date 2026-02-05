require 'rails_helper'

RSpec.describe IncrementCounterWorker do
  describe 'with advisory lock protection' do
    let!(:counter) { Counter.create!(name: 'test_counter', count: 0) }
    let(:num_workers) { 10 }
    let(:increments_per_worker) { 5 }
    let(:expected_count) { num_workers * increments_per_worker }

    it 'preserves all updates when workers run concurrently' do
      Sidekiq::Testing.inline!

      threads = []
      num_workers.times do
        threads << Thread.new do
          increments_per_worker.times do
            IncrementCounterWorker.new.perform(counter.id, 1)
          end
        end
      end

      threads.each(&:join)
      counter.reload

      puts "Expected count: #{expected_count}"
      puts "Actual count: #{counter.count}"

      # With advisory locks, all updates are preserved
      expect(counter.count).to eq(expected_count)
    end

    it 'also works with atomic SQL updates' do
      Sidekiq::Testing.inline!

      threads = []
      num_workers.times do
        threads << Thread.new do
          increments_per_worker.times do
            SafeIncrementCounterWorker.new.perform(counter.id, 1)
          end
        end
      end

      threads.each(&:join)
      counter.reload

      puts "Safe worker - Expected count: #{expected_count}"
      puts "Safe worker - Actual count: #{counter.count}"

      expect(counter.count).to eq(expected_count)
    end
  end

  describe 'single worker behavior' do
    let!(:counter) { Counter.create!(name: 'single_test', count: 0) }

    it 'increments correctly when run serially' do
      Sidekiq::Testing.inline!

      5.times { IncrementCounterWorker.new.perform(counter.id, 1) }

      counter.reload
      expect(counter.count).to eq(5)
    end
  end
end
