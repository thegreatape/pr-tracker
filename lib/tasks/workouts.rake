namespace :workouts do
  desc "Re-parse every workout's raw text into exercise sets (e.g. after a parser change), then recompute PRs"
  task reparse: :environment do
    count = 0
    Workout.suppressing_cardio_broadcasts do
      Workout.find_each do |workout|
        next if workout.raw_text.blank?

        workout.update_from_form(date: workout.date, raw_text: workout.raw_text)
        count += 1
      end
    end
    PrFinder.update
    puts "Re-parsed #{count} workouts"
  end
end
