import { Controller } from "@hotwired/stimulus"

// Calibre (select2 com tags), grupo da arma e uso autorizado.
// O catálogo (com o grupo de cada entrada) vem do servidor; a regra em Ruby (Weapon#suggested_weapon_group)
// é a testada. Aqui repetimos o lookup, a exceção ALRSP e a regra de arma longa semi-automática.
export default class extends Controller {
  static targets = [ "type", "bore", "caliber", "action", "group", "use", "suggestion" ]
  static values = { catalog: Array, mode: String, autofilled: Boolean }

  connect() {
    this.refreshCaliberOptions()
    $(this.caliberTarget).select2({
      tags: true,
      width: "100%",
      placeholder: "Selecione ou digite o calibre",
      allowClear: true
    })
    this.onCaliberChange = () => this.inputChanged()
    $(this.caliberTarget).on("change", this.onCaliberChange)
    if (this.modeValue === "new") this.showSuggestion(this.suggestedGroup())
  }

  disconnect() {
    $(this.caliberTarget).off("change", this.onCaliberChange)
    $(this.caliberTarget).select2("destroy")
  }

  typeOrBoreChanged() {
    this.refreshCaliberOptions({ keepCurrent: this.modeValue !== "new" })
    this.inputChanged()
  }

  inputChanged() {
    const suggested = this.suggestedGroup()
    if (this.modeValue === "new") {
      this.groupTarget.value = suggested || ""
      if (suggested) this.fillUseFromGroup()
    } else if (!this.groupTarget.value || this.autofilledValue) {
      this.groupTarget.value = suggested || ""
      this.autofilledValue = !!suggested
      this.fillUseFromGroup()
    }
    this.showSuggestion(suggested)
  }

  groupChanged() {
    if (this.modeValue !== "new") this.autofilledValue = false
    this.fillUseFromGroup()
    this.showSuggestion(this.suggestedGroup())
  }

  fillUseFromGroup() {
    const group = this.groupTarget.value
    if (!group) return
    this.useTarget.value = group.endsWith("R") ? "restrito" : "permitido"
  }

  showSuggestion(suggested) {
    const group = this.groupTarget.value
    let text = ""
    if (this.autofilledValue && group) {
      text = "Grupo preenchido automaticamente pela sugestão. Confira antes de salvar."
    } else if (suggested && suggested !== group) {
      text = this.modeValue === "new" && group
        ? `Grupo alterado manualmente. Sugestão: ${suggested}`
        : `Sugestão: ${suggested}`
    }
    this.suggestionTarget.textContent = text
  }

  porte() {
    return [ "pistola", "revolver" ].includes(this.typeTarget.value) ? "curta" : "longa"
  }

  suggestedGroup() {
    const caliber = this.caliberTarget.value
    const entry = this.catalogValue.find(e =>
      e.nome === caliber && e.porte === this.porte() && e.alma === this.boreTarget.value)

    if (entry && entry.grupo === "ALRP" && caliber === ".22 LR" && this.actionTarget.value === "semi-automático") {
      return "ALRSP"
    }

    if (this.porte() === "longa" && this.actionTarget.value === "semi-automático") {
      return this.boreTarget.value === "lisa" ? "ALLR" : "ALRR"
    }

    return entry ? entry.grupo : null
  }

  refreshCaliberOptions({ keepCurrent = true } = {}) {
    const select = this.caliberTarget
    const current = keepCurrent ? select.value : ""
    const names = this.catalogValue
      .filter(e => e.porte === this.porte() && e.alma === this.boreTarget.value)
      .map(e => e.nome)
    if (current && !names.includes(current)) names.push(current)

    select.innerHTML = ""
    select.add(new Option("", ""))
    names.forEach(name => select.add(new Option(name, name, false, name === current)))
    select.value = current
    $(select).trigger("change.select2")
  }
}
