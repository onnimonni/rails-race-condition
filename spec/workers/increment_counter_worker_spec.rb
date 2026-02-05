require 'rails_helper'

RSpec.describe IncrementCounterWorker do
  describe 'race condition demonstration' do
    let!(:counter) { Counter.create!(name: 'test_counter', count: 0) }
    let(:num_workers) { 10 }
    let(:increments_per_worker) { 5 }
    let(:expected_count) { num_workers * increments_per_worker }

    it 'loses updates due to race condition when workers run concurrently' do
      # Use inline mode to run workers in threads (simulating concurrency)
      Sidekiq::Testing.inline!

      threads = []
      num_workers.times do
        threads << Thread.new do
          increments_per_worker.times do
            IncrementCounterWorker.new.perform(counter.id, 1)
          end
        end
      end

      # Wait for all threads to complete
      threads.each(&:join)

      # Reload the counter from database
      counter.reload

      # Due to race conditions, final count will be LESS than expected
      # because multiple workers read the same value before any writes
      puts "Expected count: #{expected_count}"
      puts "Actual count: #{counter.count}"
      puts "Lost updates: #{expected_count - counter.count}"

      # The race condition causes lost updates
      # We expect the actual count to be less than expected
      expect(counter.count).to be < expected_count
    end

    it 'maintains correct count when using atomic SQL updates' do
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

      # With atomic updates, no updates are lost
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
