import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["loader", "error", "errorMessage", "noResults", "results", "resultsList"]

    connect() {
        this.performSearch()
    }

    async performSearch() {
        // Show loader, hide other states
        this.showLoader()

        try {
            const response = await fetch('/fingerprint_verifications/search', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-CSRF-Token': document.querySelector('[name="csrf-token"]').content
                }
            })

            const data = await response.json()

            if (!response.ok || !data.success) {
                this.showError(data.error || 'Erro ao processar a solicitação')
                return
            }

            if (data.partners && data.partners.length > 0) {
                this.showResults(data.partners)
            } else {
                this.showNoResults()
            }
        } catch (error) {
            console.error('Fingerprint search error:', error)
            this.showError('Erro ao conectar com o servidor. Verifique se o leitor biométrico está conectado.')
        }
    }

    showLoader() {
        this.loaderTarget.classList.remove('hidden')
        this.errorTarget.classList.add('hidden')
        this.noResultsTarget.classList.add('hidden')
        this.resultsTarget.classList.add('hidden')
    }

    showError(message) {
        this.errorMessageTarget.textContent = message
        this.loaderTarget.classList.add('hidden')
        this.errorTarget.classList.remove('hidden')
        this.noResultsTarget.classList.add('hidden')
        this.resultsTarget.classList.add('hidden')
    }

    showNoResults() {
        this.loaderTarget.classList.add('hidden')
        this.errorTarget.classList.add('hidden')
        this.noResultsTarget.classList.remove('hidden')
        this.resultsTarget.classList.add('hidden')
    }

    showResults(partners) {
        this.loaderTarget.classList.add('hidden')
        this.errorTarget.classList.add('hidden')
        this.noResultsTarget.classList.add('hidden')
        this.resultsTarget.classList.remove('hidden')

        // Clear previous results securely
        while (this.resultsListTarget.firstChild) {
            this.resultsListTarget.removeChild(this.resultsListTarget.firstChild)
        }

        // Sort partners by score (highest first)
        const sortedPartners = partners.sort((a, b) => b.score - a.score)

        // Create result cards for each partner
        sortedPartners.forEach((partner, index) => {
            const card = this.createPartnerCard(partner, index + 1)
            this.resultsListTarget.appendChild(card)
        })
    }

    createPartnerCard(partner, rank) {
        const card = document.createElement('div')
        card.className = 'result-card'

        const scorePercentage = Math.round(partner.score)
        const scoreBadgeClass = scorePercentage >= 80 ? 'badge-green' : scorePercentage >= 60 ? 'badge-amber' : 'badge-red'

        // Header section
        const headerDiv = document.createElement('div')
        headerDiv.className = 'result-head'

        const headerContent = document.createElement('div')

        const badgeContainer = document.createElement('div')
        badgeContainer.className = 'flex items-center gap-2 mb-2'

        const rankBadge = document.createElement('span')
        rankBadge.className = 'badge badge-gray'
        rankBadge.textContent = `#${rank}`

        const scoreBadge = document.createElement('span')
        scoreBadge.className = `badge ${scoreBadgeClass}`
        scoreBadge.textContent = `Score ${scorePercentage}`

        badgeContainer.appendChild(rankBadge)
        badgeContainer.appendChild(scoreBadge)

        const nameHeading = document.createElement('div')
        nameHeading.className = 'result-name'
        nameHeading.textContent = partner.name

        headerContent.appendChild(badgeContainer)
        headerContent.appendChild(nameHeading)
        headerDiv.appendChild(headerContent)

        // Details grid
        const detailsGrid = document.createElement('div')
        detailsGrid.className = 'result-grid'

        const cpfDiv = document.createElement('div')
        const cpfLabel = document.createElement('div')
        cpfLabel.className = 'k'
        cpfLabel.textContent = 'CPF'
        const cpfValue = document.createElement('div')
        cpfValue.className = 'v'
        cpfValue.textContent = this.formatCPF(partner.cpf)
        cpfDiv.appendChild(cpfLabel)
        cpfDiv.appendChild(cpfValue)

        const crDiv = document.createElement('div')
        const crLabel = document.createElement('div')
        crLabel.className = 'k'
        crLabel.textContent = 'CR'
        const crValue = document.createElement('div')
        crValue.className = 'v'
        crValue.textContent = partner.registry_certificate || 'N/A'
        crDiv.appendChild(crLabel)
        crDiv.appendChild(crValue)

        const filiationDiv = document.createElement('div')
        filiationDiv.className = 'col-span-2'
        const filiationLabel = document.createElement('div')
        filiationLabel.className = 'k'
        filiationLabel.textContent = 'Número de Filiação'
        const filiationValue = document.createElement('div')
        filiationValue.className = 'v'
        filiationValue.textContent = partner.filiation_number || 'N/A'
        filiationDiv.appendChild(filiationLabel)
        filiationDiv.appendChild(filiationValue)

        detailsGrid.appendChild(cpfDiv)
        detailsGrid.appendChild(crDiv)
        detailsGrid.appendChild(filiationDiv)

        // Action section
        const actionDiv = document.createElement('div')
        actionDiv.className = 'result-actions'

        const detailsLink = document.createElement('a')
        detailsLink.href = `/partners/${partner.id}`
        detailsLink.className = 'btn btn-secondary btn-sm'
        detailsLink.textContent = 'Ver Detalhes do Sócio'

        const eventLink = document.createElement('a')
        eventLink.href = `/events/new?partner_id=${partner.id}&return_to=/partners/${partner.id}`
        eventLink.className = 'btn btn-primary btn-sm'
        eventLink.textContent = 'Registrar Habitualidade'

        const weaponLink = document.createElement('a')
        weaponLink.href = `/weapons/new?partner_id=${partner.id}&return_to=/partners/${partner.id}`
        weaponLink.className = 'btn btn-secondary btn-sm'
        weaponLink.textContent = 'Registrar Arma'

        actionDiv.appendChild(detailsLink)
        actionDiv.appendChild(eventLink)
        actionDiv.appendChild(weaponLink)

        // Assemble the card
        card.appendChild(headerDiv)
        card.appendChild(detailsGrid)
        card.appendChild(actionDiv)

        return card
    }

    formatCPF(cpf) {
        if (!cpf) return 'N/A'
        // Format CPF as XXX.XXX.XXX-XX
        const cleaned = cpf.replace(/\D/g, '')
        return cleaned.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, '$1.$2.$3-$4')
    }

    retry() {
        this.performSearch()
    }
}
