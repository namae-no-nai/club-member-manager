import { Controller } from "@hotwired/stimulus"

// Calibre (select2 com tags), grupo da arma e uso autorizado.
// O catálogo (com grupo, alma e uso de cada entrada) vem do servidor; a regra em Ruby
// (Weapon#suggested_weapon_group) é a testada. Aqui repetimos a classificação por tipo:
// curta usa o calibre; carabina usa calibre + alma; espingarda usa funcionamento + alma.
// ALRSP é a exceção de qualquer arma longa (carabina ou espingarda) .22 LR semi-automática,
// independente da alma.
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

  typeOrBoreChanged(event) {
    // A Alma não filtra mais os calibres: só recarrega a lista quando o Tipo muda.
    if (event?.target === this.typeTarget) {
      this.refreshCaliberOptions({ keepCurrent: this.modeValue !== "new" })
    }
    this.inputChanged()
  }

  inputChanged() {
    const suggested = this.suggestedGroup()
    if (!this.groupTarget.value || this.autofilledValue) {
      this.groupTarget.value = suggested || ""
      this.autofilledValue = !!suggested
      this.fillUseFromGroup()
    }
    this.showSuggestion(suggested)
  }

  groupChanged() {
    this.autofilledValue = false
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
    const type = this.typeTarget.value
    const caliber = this.caliberTarget.value
    const action = this.actionTarget.value
    const alma = this.boreTarget.value

    if (type === "pistola" || type === "revolver") {
      const entry = this.catalogValue.find(e => e.nome === caliber && e.porte === "curta")
      return entry ? entry.grupo : null
    }

    if (this.isAlrsp(caliber, action)) return "ALRSP"

    if (type === "carabina") {
      const entry = this.catalogValue.find(e => e.nome === caliber && e.porte === "longa")
      return entry ? this.longGroup(entry.uso, alma) : null
    }

    if (type === "espingarda") {
      const uso = action === "semi-automático" ? "restrito" : "permitido"
      return this.longGroup(uso, alma)
    }

    return null
  }

  isAlrsp(caliber, action) {
    return caliber === ".22 LR" && action === "semi-automático"
  }

  longGroup(uso, alma) {
    if (!alma) return null
    return `${alma === "lisa" ? "ALL" : "ALR"}${uso === "restrito" ? "R" : "P"}`
  }

  refreshCaliberOptions({ keepCurrent = true } = {}) {
    const select = this.caliberTarget
    const current = keepCurrent ? select.value : ""
    const names = this.catalogValue
      .filter(e => e.porte === this.porte())
      .map(e => e.nome)
    if (current && !names.includes(current)) names.push(current)

    select.innerHTML = ""
    select.add(new Option("", ""))
    names.forEach(name => select.add(new Option(name, name, false, name === current)))
    select.value = current
    $(select).trigger("change.select2")
  }
}
