import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "destroy"
  ]
  static values = {
    persisted: { type: Boolean, default: false },
  }

  remove(event) {
    event.preventDefault()
    if (this.persistedValue) {
      this.destroyTarget.checked = !this.destroyTarget.checked
    } else {
      this.element.remove()
    }
  }
}