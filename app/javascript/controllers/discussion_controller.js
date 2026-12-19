import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["list", "more"]

  connect() {
    this.shown = 2
    this.render()
  }

  sort(event) {
    const order = event.target.value
    const items = Array.from(this.listTarget.children)
    const score = item => Number(item.querySelector(".M_FeedUseful span").textContent)
    items.sort((a, b) => {
      const recent = b.dataset.posted - a.dataset.posted || b.dataset.id - a.dataset.id
      if (order === "popular") return score(b) - score(a) || recent
      return order === "old" ? -recent : recent
    })
    this.listTarget.replaceChildren(...items)
    this.render()
  }

  more() {
    this.shown += 5
    this.render()
  }

  render() {
    const items = Array.from(this.listTarget.children)
    items.forEach((item, index) => { item.hidden = index >= this.shown })
    const count = Math.min(5, items.length - this.shown)
    this.moreTarget.hidden = count <= 0
    const word = count === 1 ? "комментарий" : count === 5 ? "комментариев" : "комментария"
    this.moreTarget.querySelector("span").textContent = `Показать ещё ${count} ${word}`
  }
}
