class Workout < ApplicationRecord
  has_many :exercise_sets, dependent: :delete_all
  belongs_to :user

  after_commit :broadcast_cardio_chart

  def self.cardio_chart_stream(user)
    [user, :cardio_chart]
  end

  def self.create_from_parsed(parsed_workout, date, user_id)
    transaction do
      create!(
        date: date,
        raw_text: parsed_workout.raw_text,
        user_id: user_id,
        exercise_sets: create_sets(parsed_workout, user_id)
      )
    end
  end

  def update_from_form(params)
    parsed_workout = Parser.new.parse(params[:raw_text])

    transaction do
      update!(
        date: params[:date],
        raw_text: params[:raw_text],
        exercise_sets: Workout.create_sets(parsed_workout, user_id)
      )
    end
  end

  def broadcast_cardio_chart
    return if Workout.suppressed_cardio_broadcasts?

    Turbo::StreamsChannel.broadcast_replace_to(
      Workout.cardio_chart_stream(user),
      target: "cardio-chart",
      partial: "workouts/cardio_chart",
      locals: { weekly_cardio: WeeklyCardio.new(user) }
    )
  end

  # For bulk operations (e.g. re-parsing every workout) that would otherwise
  # broadcast once per workout.
  def self.suppressing_cardio_broadcasts
    previous = Thread.current[:suppress_cardio_broadcasts]
    Thread.current[:suppress_cardio_broadcasts] = true
    yield
  ensure
    Thread.current[:suppress_cardio_broadcasts] = previous
  end

  def self.suppressed_cardio_broadcasts?
    Thread.current[:suppress_cardio_broadcasts]
  end

  private
  def self.create_sets(parsed_workout, user_id)
    parsed_workout.exercise_sets.map do |parsed_exercise_set|
      exercise = Exercise.find_or_create_by!(name: parsed_exercise_set.exercise.name)
      ExerciseSet.new(
        bodyweight:       parsed_exercise_set.bodyweight,
        duration_seconds: parsed_exercise_set.duration_seconds,
        weight_lbs:       parsed_exercise_set.weight_lbs,
        reps:             parsed_exercise_set.reps,
        line_number:      parsed_exercise_set.line_number,
        user_id:          user_id,
        exercise:         exercise
      )
    end
  end
end
