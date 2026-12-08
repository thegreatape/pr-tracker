class CardioChartWorker
  include Sidekiq::Job

  def perform(user_id)
    user = User.find(user_id)
    Turbo::StreamsChannel.broadcast_replace_to(
      Workout.cardio_chart_stream(user),
      target: "cardio-chart",
      partial: "workouts/cardio_chart",
      locals: { weekly_cardio: WeeklyCardio.new(user) }
    )
  end
end
