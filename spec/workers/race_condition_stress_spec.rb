require 'rails_helper'
require 'concurrent'

RSpec.describe 'Race Condition Stress Test' do
  describe 'multiple concurrent updates to same record' do
    let!(:counter) { Counter.create!(name: 'stress_test', count: 0) }

    context 'with increasing concurrency (demonstrates read-modify-write race)' do
      [5, 10, 20, 50].each do |num_threads|
        it "demonstrates lost updates with #{num_threads} concurrent threads" do
          Sidekiq::Testing.inline!

          threads = []
          num_threads.times do
            threads << Thread.new do
              10.times do
                IncrementCounterWorker.new.perform(counter.id, 1)
              end
            end
          end

          threads.each(&:join)
          counter.reload

          expected = num_threads * 10
          actual = counter.count
          lost = expected - actual
          loss_percent = (lost.to_f / expected * 100).round(1)

          puts "Threads: #{num_threads}, Expected: #{expected}, Actual: #{actual}, Lost: #{lost} (#{loss_percent}%)"

          # With race conditions, actual count will be less than expected
          # Higher concurrency = more lost updates
          expect(actual).to be < expected
        end
      end
    end

    context 'with atomic SQL updates (safe approach)' do
      [5, 10, 20, 50].each do |num_threads|
        it "preserves all updates with #{num_threads} concurrent threads" do
          Sidekiq::Testing.inline!

          threads = []
          num_threads.times do
            threads << Thread.new do
              10.times do
                SafeIncrementCounterWorker.new.perform(counter.id, 1)
              end
            end
          end

          threads.each(&:join)
          counter.reload

          expected = num_threads * 10
          puts "Safe (atomic) - Threads: #{num_threads}, Expected: #{expected}, Actual: #{counter.count}"

          # With atomic updates, all updates are preserved
          expect(counter.count).to eq(expected)
        end
      end
    end

    context 'with pessimistic locking (database row lock)' do
      it 'prevents lost updates using database locking' do
        Sidekiq::Testing.inline!
        num_threads = 20

        threads = []
        num_threads.times do
          threads << Thread.new do
            5.times do
              Counter.transaction do
                # Use FOR UPDATE to lock the row
                locked_counter = Counter.lock.find(counter.id)
                sleep(0.01)
                locked_counter.update!(count: locked_counter.count + 1)
              end
            end
          end
        end

        threads.each(&:join)
        counter.reload

        expected = num_threads * 5
        puts "Pessimistic lock - Expected: #{expected}, Actual: #{counter.count}"

        # With locking, all updates are preserved
        expect(counter.count).to eq(expected)
      end
    end
  end
end
