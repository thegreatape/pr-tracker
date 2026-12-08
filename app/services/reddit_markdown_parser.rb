class RedditMarkdownParser
  SETS_RE = /
    (\s*[-\*]\s*)?                  # optional leading dash or star surrounded by optional whitespace
    (?<name>[\w\s]*?)               # name of exercise
    (\s*-\s*)?                      # optional dash surrounded by optional whitespace
    (                               # either:
      (                             #
      (?<sets>\d+)                  #   sets
      \s*x\s*                       #   x surrounded by optional whitespace
      (?<reps>\d+)                  #   reps
      )                             #
      |                             # OR
      (?<rep_counts>(               #
        [\d\/]                      #   any number of rep count slash rep count slash rep count
        |                           #   OR
        (\d+\([HMEhme]\)\s*),?      #   rep count with an optional hardness rating: H or M or E
      )+)                           #
    )                               #
    \s*x\s*                         # x surrounded by optional whitespace
    (?<weight>[\d\.]+|BW|\w+\sband) # weight (or BW for bodyweight or band)
    (?<units>lbs|kg)?               # optional units
    /x

  TITLE_RE = /^\*\*/
  COMMENT_RE = /^\/\//
  LINE_OR_SUPERSET_RE = /\n|\s*- SS w\/\s*/
  TOP_SET_RE = /(?<name>[\w\s]*?)(\s*-\s*)\s*\d+\s*x\s*\d+,\s*\d+\s*x\s*\d+/
  GG_SET_RE = /
  (?<name>[\w\s]*?)                      # exercise name
  (\s*-\s*)\s*                           # dash
  (?<rep_max_set>\d+\([HMEhme]\)\s*),\s* # rep count with hardness rating: H or M or E
  (?<backoff_sets>[\d\/]+)               # any number of rep count slash rep count slash rep count
  \s*x\s*                                # x surrounded by optional whitespace
  (?<weight>[\d\.]+|BW|\w+\sband)        # weight (or BW for bodyweight or band)
  (?<units>lbs|kg)?                      # optional units
  /x

  # looks like:
  #   * 45 min bike
  #   * 65 min ruck @ 30lbs
  CARDIO_RE = /
    ^\s*([-\*]\s*)?                 # optional leading dash or star
    (?<duration>\d+)                # duration
    \s*                             # optional whitespace
    (?<units>min(ute)?s?|h(ou)?rs?) # units
    \s+                             # whitespace
    (?<name>[a-z][\w\s]*?)          # name of exercise
    \s*(@.*)?                       # optional "@ 30lbs" style notes
    \s*$
    /xi

  # looks like:
  #   * bike intervals: 4 x 2 min hard / 3 min easy
  CARDIO_INTERVALS_RE = /
    ^\s*([-\*]\s*)?                  # optional leading dash or star
    (?<name>[a-z][\w\s]*?)           # name of exercise
    \s*:\s*                          # colon
    (?<rounds>\d+)\s*x\s*            # number of rounds
    (?<work>\d+)\s*mins?\b[^\/]*     # work interval length
    \/\s*                            # slash
    (?<rest>\d+)\s*mins?\b           # rest interval length
    /xi

  SplitLine = Struct.new(:line, :original_text_index)

  def parse(contents)
    workout = Parser::Workout.new(exercise_sets: [])
    lines = contents.split(LINE_OR_SUPERSET_RE).each_with_index.flat_map do |line, index|
      if match = TOP_SET_RE.match(line)
        top_set, backoff_sets = line.split(/,\s*/)
        backoff_sets = "#{match[:name]} #{backoff_sets}"
        [SplitLine.new(top_set, index), SplitLine.new(backoff_sets, index)]
      elsif match = GG_SET_RE.match(line)
        top_set, backoff_sets = line.split(/,\s*/)
        top_set = "#{top_set}x#{match[:weight]}"
        backoff_sets = "#{match[:name]} #{backoff_sets}"
        [SplitLine.new(top_set, index), SplitLine.new(backoff_sets, index)]
      else
        SplitLine.new(line, index)
      end
    end

    lines.each do |split_line|
      line = split_line.line
      index = split_line.original_text_index

      if match = CARDIO_RE.match(line)
        duration_minutes = match[:duration].to_i
        duration_minutes *= 60 if match[:units].downcase.start_with?("h")
        workout.exercise_sets << cardio_set(match[:name], duration_minutes, index)
      elsif match = CARDIO_INTERVALS_RE.match(line)
        duration_minutes = match[:rounds].to_i * (match[:work].to_i + match[:rest].to_i)
        workout.exercise_sets << cardio_set(match[:name], duration_minutes, index)
      elsif match = SETS_RE.match(line)
        # puts line
        # puts "name: #{match[:name]}"
        # puts "reps: #{match[:reps]}"
        # puts "sets: #{match[:sets]}"
        # puts "rep_counts: #{match[:rep_counts]}"
        # puts "weight: #{match[:weight]}"

        name = match[:name].squish.titleize
        exercise = Parser::Exercise.new(name: name)

        reps_by_set = if rep_counts = match[:rep_counts]
           rep_counts.split('/')
        else
          set_count = (match[:sets] || 1).to_i
          [match[:reps].to_i] * set_count
        end

        reps_by_set.each do |reps|
          is_bodyweight = match[:weight] =~ /(BW|\w+ band)/
          weight = is_bodyweight ? nil : match[:weight].to_f
          if match[:units] == "kg"
            weight = weight * 2.2
          end
          workout.exercise_sets << Parser::ExerciseSet.new(reps: reps.to_i, weight_lbs: weight, exercise: exercise, bodyweight: is_bodyweight, line_number: index+1)
        end
      elsif line.match(COMMENT_RE)
        # ignore
      elsif !line.match(TITLE_RE)
        if !line.chomp.empty?
          $stderr.puts "didn't match line |#{line}|"
          #raise "didn't match line:\n#{line}"
        end
      end
    end
    workout
  end

  private

  def cardio_set(name, duration_minutes, index)
    Parser::ExerciseSet.new(
      exercise: Parser::Exercise.new(name: name.squish.titleize),
      duration_seconds: duration_minutes * 60,
      line_number: index + 1
    )
  end
end
