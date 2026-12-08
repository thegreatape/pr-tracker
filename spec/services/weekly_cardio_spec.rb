require 'rails_helper'

describe WeeklyCardio do
  let(:user) { FactoryBot.create(:user) }
  let(:other_user) { FactoryBot.create(:user) }
  # a Wednesday
  let(:today) { Date.new(2026, 12, 9) }

  def log(text, date, user_id: user.id)
    Workout.create_from_parsed(Parser.new.parse(text), date, user_id)
  end

  it "totals cardio minutes per Monday-starting week for the last 13 weeks" do
    log(<<~WORKOUT, Date.new(2026, 12, 7))
      * 30 min bike
    WORKOUT
    log(<<~WORKOUT, Date.new(2026, 12, 8))
      * Bench - 5 x 5 x 185
      * 45 min ruck @ 30lbs
    WORKOUT
    log(<<~WORKOUT, Date.new(2026, 12, 6))
      * 60 min bike
      * 100 min ruck
    WORKOUT
    log(<<~WORKOUT, Date.new(2026, 12, 2))
      #Bike
      20 min
    WORKOUT
    # outside the window
    log("* 90 min bike", Date.new(2026, 9, 6))
    # another user's cardio
    log("* 90 min bike", Date.new(2026, 12, 8), user_id: other_user.id)

    weeks = WeeklyCardio.new(user, today: today).weeks

    expect(weeks.size).to eq(13)
    expect(weeks.first.start_date).to eq(Date.new(2026, 9, 14))
    expect(weeks.last.start_date).to eq(Date.new(2026, 12, 7))
    expect(weeks.map(&:in_progress)).to eq([false] * 12 + [true])

    current, previous = weeks.last, weeks[-2]
    expect(current.minutes).to eq(75)
    expect(current.met_goal?).to be false
    expect(current.remaining_minutes).to eq(75)

    expect(previous.minutes).to eq(180)
    expect(previous.met_goal?).to be true
    expect(previous.remaining_minutes).to eq(0)

    expect(weeks[0..-3].map(&:minutes)).to all eq(0)
  end
end
