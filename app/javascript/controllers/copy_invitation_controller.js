import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["url", "status"]

  async copy() {
    try {
      await navigator.clipboard.writeText(this.urlTarget.value)
      this.statusTarget.textContent = "Ссылка скопирована."
    } catch {
      this.urlTarget.select()
      this.statusTarget.textContent = "Ссылка выделена. Скопируйте её вручную."
    }
  }
}
