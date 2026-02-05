# Worker that safely increments a counter using atomic SQL update
# No race condition because the increment happens in a single SQL statement
class SafeIncrementCounterWorker
  include Sidekiq::Job

  def perform(counter_id, increment_by = 1)
    # Simulate some processing time (same as buggy worker)
    sleep(0.01)

    # Safe: atomic SQL increment, no read-modify-write race
    Counter.where(id: counter_id).update_all("count = count + #{increment_by.to_i}")
  end
end
