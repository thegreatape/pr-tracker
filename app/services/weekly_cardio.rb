# Weekly totals of cardio minutes (any exercise set with a duration), for the
# last WEEK_COUNT weeks (Sunday through Saturday) ending with the current,
# in-progress week.
class WeeklyCardio
  GOAL_MINUTES = 150
  WEEK_COUNT = 7
  WEEK_START = :sunday

  Week = Struct.new(:start_date, :minutes, :in_progress, keyword_init: true) do
    def end_date
      start_date.end_of_week(WEEK_START)
    end

    def met_goal?
      minutes >= GOAL_MINUTES
    end

    def remaining_minutes
      [GOAL_MINUTES - minutes, 0].max
    end
  end

  attr_reader :user, :today

  def initialize(user, today: Date.today)
    @user = user
    @today = today
  end

  def goal_minutes
    GOAL_MINUTES
  end

  def weeks
    @weeks ||= begin
      current_week_start = today.beginning_of_week(WEEK_START)
      first_week_start = current_week_start - (WEEK_COUNT - 1).weeks

      seconds_by_date = user.exercise_sets
        .joins(:workout)
        .where(workouts: { date: first_week_start..current_week_start.end_of_week(WEEK_START) })
        .where.not(duration_seconds: nil)
        .group("workouts.date")
        .sum(:duration_seconds)

      seconds_by_week = Hash.new(0)
      seconds_by_date.each do |date, seconds|
        seconds_by_week[date.beginning_of_week(WEEK_START)] += seconds
      end

      (0...WEEK_COUNT).map do |i|
        start_date = first_week_start + i.weeks
        Week.new(
          start_date: start_date,
          minutes: seconds_by_week[start_date] / 60,
          in_progress: start_date == current_week_start
        )
      end
    end
  end

  def current_week
    weeks.last
  end
end
