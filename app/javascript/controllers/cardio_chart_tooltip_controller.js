import { Controller } from "@hotwired/stimulus"

// Hover/focus tooltip for the weekly cardio bar chart.
// Each bar <g> passes its label text as Stimulus action params.
export default class extends Controller {
  static targets = ["tooltip", "title", "value", "status"]

  connect() {
    this.hide = this.hide.bind(this)
    this.scroller = this.element.querySelector(".cardio-chart-scroll")
    this.scroller?.addEventListener("scroll", this.hide, { passive: true })
  }

  disconnect() {
    this.scroller?.removeEventListener("scroll", this.hide)
  }

  show(event) {
    const { title, value, status } = event.params
    this.titleTarget.textContent = title
    this.valueTarget.textContent = value
    this.statusTarget.textContent = status
    this.tooltipTarget.hidden = false

    // sit just above the bar and any "to go" marker (or the baseline, for a
    // week with no cardio)
    const column = event.currentTarget.querySelector(".cardio-hit").getBoundingClientRect()
    const marks = event.currentTarget.querySelectorAll(".cardio-bar-fill, .cardio-remaining-label")
    const barTop = Math.min(column.bottom, ...Array.from(marks, (mark) => mark.getBoundingClientRect().top))
    const card = this.element.getBoundingClientRect()
    const tip = this.tooltipTarget.getBoundingClientRect()

    // centered over the bar's column, kept inside the card
    const centerX = column.left + column.width / 2 - card.left
    const left = Math.min(Math.max(centerX - tip.width / 2, 4), card.width - tip.width - 4)
    const top = barTop - card.top - tip.height - 8

    this.tooltipTarget.style.left = `${left}px`
    this.tooltipTarget.style.top = `${Math.max(top, 4)}px`
  }

  hide() {
    this.tooltipTarget.hidden = true
  }
}
