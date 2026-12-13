# Geometry for the weekly cardio bar chart, rendered as inline SVG in
# workouts/_cardio_chart so it can be re-rendered and broadcast server-side.
module CardioChartHelper
  class CardioChartLayout
    HEIGHT = 240
    MARGIN = { top: 28, right: 12, bottom: 32, left: 40 }.freeze
    BAR_WIDTH = 24
    # Horizontal room per week, in viewBox units. The chart's width grows with
    # the number of weeks so bars and text stay a consistent size.
    BAND_WIDTH = 48
    # The narrowest the chart may render, as a fraction of its viewBox width,
    # before it scrolls instead (keeps 11px labels at >= ~8px on screen).
    MIN_SCALE = 0.75
    CORNER_RADIUS = 4

    Bar = Struct.new(:week, :x, :y, :height, :goal_y, keyword_init: true) do
      def center_x
        x + BAR_WIDTH / 2.0
      end
    end

    attr_reader :weekly_cardio

    def initialize(weekly_cardio)
      @weekly_cardio = weekly_cardio
    end

    def width = MARGIN[:left] + weekly_cardio.weeks.size * BAND_WIDTH + MARGIN[:right]
    def min_width_px = (width * MIN_SCALE).round
    def height = HEIGHT
    def bar_width = BAR_WIDTH
    def plot_left = MARGIN[:left]
    def plot_right = width - MARGIN[:right]
    def plot_top = MARGIN[:top]
    def baseline_y = HEIGHT - MARGIN[:bottom]
    def plot_height = baseline_y - plot_top
    def band_width = BAND_WIDTH

    def y_max
      @y_max ||= begin
        peak = [weekly_cardio.weeks.map(&:minutes).max.to_i, weekly_cardio.goal_minutes].max
        ((peak * 1.1) / tick_step_for(peak)).ceil * tick_step_for(peak)
      end
    end

    def tick_step
      tick_step_for(y_max)
    end

    def ticks
      (0..y_max).step(tick_step).to_a
    end

    def y_for(minutes)
      (baseline_y - plot_height * minutes.to_f / y_max).round(1)
    end

    def goal_y
      y_for(weekly_cardio.goal_minutes)
    end

    def bars
      weekly_cardio.weeks.each_with_index.map do |week, i|
        top = y_for(week.minutes)
        Bar.new(
          week: week,
          x: (plot_left + i * band_width + (band_width - BAR_WIDTH) / 2).round(1),
          y: top,
          height: (baseline_y - top).round(1),
          goal_y: goal_y
        )
      end
    end

    # Column with a rounded data-end and a square baseline.
    def bar_path(bar)
      return nil if bar.height <= 0

      r = [CORNER_RADIUS, bar.height, BAR_WIDTH / 2].min
      x0 = bar.x
      x1 = bar.x + BAR_WIDTH
      y0 = bar.y
      y1 = baseline_y
      "M#{x0},#{y1} V#{y0 + r} Q#{x0},#{y0} #{x0 + r},#{y0} " \
        "H#{x1 - r} Q#{x1},#{y0} #{x1},#{y0 + r} V#{y1} Z"
    end

    private

    def tick_step_for(minutes)
      minutes > 300 ? 100 : 50
    end
  end

  def cardio_chart_layout(weekly_cardio)
    CardioChartLayout.new(weekly_cardio)
  end

  def cardio_bar_class(week)
    classes = ["cardio-bar"]
    classes << (week.met_goal? ? "is-met" : "is-under")
    classes << "is-in-progress" if week.in_progress
    classes.join(" ")
  end

  def cardio_week_label(week)
    week.in_progress ? "This week" : week.start_date.strftime("%b %-d")
  end

  def cardio_week_tooltip(week)
    start_date, end_date = week.start_date, week.end_date
    range = if start_date.month == end_date.month
      "#{start_date.strftime('%b %-d')}–#{end_date.strftime('%-d')}"
    else
      "#{start_date.strftime('%b %-d')} – #{end_date.strftime('%b %-d')}"
    end

    status = if week.met_goal?
      "✓ Goal met"
    elsif week.in_progress
      "#{week.remaining_minutes} min to go"
    else
      "#{week.remaining_minutes} min short"
    end

    {
      title: week.in_progress ? "This week · #{range}" : range,
      value: "#{week.minutes} min",
      status: status
    }
  end

  def cardio_week_description(week, goal_minutes)
    range = "#{week.start_date.strftime('%b %-d')}–#{week.end_date.strftime('%b %-d')}"
    status = if week.met_goal?
      "goal met"
    elsif week.in_progress
      "#{week.remaining_minutes} min to go"
    else
      "#{week.remaining_minutes} min short of #{goal_minutes}"
    end
    "#{week.in_progress ? 'This week' : 'Week of'} #{range}: #{week.minutes} min (#{status})"
  end
end
