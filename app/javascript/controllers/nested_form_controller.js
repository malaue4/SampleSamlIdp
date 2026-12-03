import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["list", "template"]
  static values = {
    nextIndex: { type: Number }
  }

  add(event) {
    event.preventDefault()
    const newNode = this.templateTarget.content.cloneNode(true)
    const index = this.nextIndexValue
    this.nextIndexValue = this.nextIndexValue + 1
    newNode.querySelectorAll("[name]").forEach(field => {
      field.name = field.name.replace("NEW_RECORD", index)
      field.id = field.id.replace("NEW_RECORD", index)
    })
    newNode.querySelectorAll("label[for*='NEW_RECORD']").forEach(label => {
      label.setAttribute("for", label.getAttribute("for").replace("NEW_RECORD", index))
    })
    this.listTarget.appendChild(newNode)
  }
}