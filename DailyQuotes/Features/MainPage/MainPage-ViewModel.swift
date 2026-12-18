//
//  MainPage-ViewModel.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 30.09.26.
//

import Foundation

extension MainPageView {
    
    @MainActor
    @Observable
    final class ViewModel {
        enum State {
            case idle
            case loading
            case loaded(Quote)
            case failed(APIError)
        }
        
        private(set) var state: State = .idle
        private(set) var greetingTime: TimeOfDay = .current
        private(set) var nextQuoteAt: Date?
        
        private var schedule = QuoteSchedule()
        private var loadedSlot: QuoteSlot?
        private var isLoading = false
        private let service: QuotesService
        
        var badgeTime: TimeOfDay { (loadedSlot ?? QuoteSlot(schedule: schedule)).period }
        
        var currentQuote: Quote? {
            if case .loaded(let quote) = state { quote } else { nil }
        }
        
        init(service: QuotesService? = nil) {
            self.service = service ?? QuotesService()
        }
        
        func keepFresh(schedule: QuoteSchedule) async {
            while !Task.isCancelled {
                await refresh(schedule: schedule)
                guard let next = nextChange() else { return }
                let delay = max(next.timeIntervalSinceNow + 1, 1)
                try? await Task.sleep(for: .seconds(delay))
            }
        }
        
        func refresh(schedule: QuoteSchedule) async {
            self.schedule = schedule
            greetingTime = .current
            nextQuoteAt = QuoteSlot.nextStart(schedule: schedule)
            await loadIfNeeded()
        }
        
        func loadIfNeeded() async {
            guard !isLoading else { return }
            let currentSlot = QuoteSlot(schedule: schedule)
            if case .loaded = state, loadedSlot == currentSlot {
                return
            }
            await load()
        }
        
        func load() async {
            guard !isLoading else { return }
            isLoading = true
            defer { isLoading = false }
            
            let slot = QuoteSlot(schedule: schedule)
            let previousState = state
            if currentQuote == nil {
                state = .loading
            }
            
            do {
                let quote = try await service.getQuote(for: slot)
                loadedSlot = slot
                state = .loaded(quote)
            } catch is CancellationError {
                state = previousState
            } catch let error as APIError {
                if currentQuote == nil { state = .failed(error) }
            } catch {
                if currentQuote == nil { state = .failed(.network(error)) }
            }
        }
        
        private func nextChange() -> Date? {
            let boundaries = TimeOfDay.allCases.compactMap {
                Calendar.current.nextDate(after: .now, atMinutes: $0.startHour * 60)
            }
            let nextSlot = QuoteSlot.nextStart(schedule: schedule)
            return (boundaries + [nextSlot].compactMap { $0 }).min()
        }
    }
}
