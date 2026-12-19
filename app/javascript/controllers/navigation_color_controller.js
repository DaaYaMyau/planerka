import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.header = this.element.querySelector(".O_HeaderNavigation, .O_MenuBar")
    this.mobile = this.element.querySelector(".M_MobileHeader")
    this.sections = this.element.querySelectorAll(".W_SectionViolet, .W_MerchContent, .O_Footer:not(.O_FooterBlue)")
    this.observer = new ResizeObserver(this.update)
    for (const element of [this.element, this.header, this.mobile, ...this.sections]) {
      if (element) this.observer.observe(element)
    }
    window.addEventListener("scroll", this.update, { passive: true })
    this.update()
  }

  disconnect() {
    this.observer.disconnect()
    window.removeEventListener("scroll", this.update)
  }

  update = () => {
    const edge = this.header?.getBoundingClientRect().bottom || this.mobile?.getBoundingClientRect().bottom
    let violet = false
    for (const section of this.sections) {
      const { top, bottom } = section.getBoundingClientRect()
      if (top <= edge && edge < bottom) {
        violet = true
        break
      }
    }
    this.element.toggleAttribute("data-blue-navigation", violet)
  }
}
