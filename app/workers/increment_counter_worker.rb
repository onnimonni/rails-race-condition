# Worker that increments a counter - has race condition!
# When multiple workers run simultaneously, they read the same value
# and write back, causing lost updates.
class IncrementCounterWorker
  include Sidekiq::Job

  # Intentionally buggy: read-modify-write without locking
  def perform(counter_id, increment_by = 1)
    counter = Counter.find(counter_id)

    # Simulate some processing time to increase chance of race condition
    sleep(0.01)

    # Bug: reading current value, incrementing in Ruby, writing back
    # Another worker can read the same value before this one writes
    current_count = counter.count
    new_count = current_count + increment_by

    counter.update!(count: new_count)
  end
end
