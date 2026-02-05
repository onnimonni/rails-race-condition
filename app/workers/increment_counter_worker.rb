# Worker that increments a counter using advisory lock to prevent race conditions
class IncrementCounterWorker
  include Sidekiq::Job

  def perform(counter_id, increment_by = 1)
    Counter.with_advisory_lock("counter_#{counter_id}") do
      counter = Counter.find(counter_id)

      # Simulate some processing time
      sleep(0.01)

      # Now safe: advisory lock ensures only one worker can execute this block
      current_count = counter.count
      new_count = current_count + increment_by

      counter.update!(count: new_count)
    end
  end
end
