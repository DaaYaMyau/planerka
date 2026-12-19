import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["text", "toggle"]

  connect() {
    this.observer = new ResizeObserver(() => this.updateToggle())
    this.observer.observe(this.textTarget)
    this.updateToggle()
  }

  disconnect() {
    this.observer.disconnect()
  }

  toggle() {
    const open = this.textTarget.classList.toggle("A_StoryTextOpen")
    this.toggleTarget.setAttribute("aria-expanded", open)
    this.toggleTarget.querySelector("span").textContent = open ? "Свернуть" : "Развернуть"
  }

  updateToggle() {
    const text = this.textTarget
    const expanded = text.classList.contains("A_StoryTextOpen")
    const original = text.style.webkitLineClamp
    text.style.webkitLineClamp = "unset"
    const fullHeight = text.getBoundingClientRect().height
    text.style.webkitLineClamp = original
    this.toggleTarget.hidden = !expanded && fullHeight <= text.getBoundingClientRect().height + 1
  }
}
