package com.paperrabbit.backend.service;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;

import com.paperrabbit.backend.dto.PaperSummaryDto;
import com.paperrabbit.backend.dto.SuggestionDto;
import com.paperrabbit.backend.dto.SuggestionDto.Kind;
import com.paperrabbit.backend.dto.SuggestionDto.LinkedPaper;

/**
 * Finds papers missing from the library, using only citations, so every suggestion can say why it is there.
 */
@Service
public class SuggestionService {

	private static final int MAX_SAVED_PAPERS = 100;
	private static final int CANDIDATES_COMPARED = 50;
	private static final int MIN_LINKS = 2;
	private static final int RECENT_YEARS = 2;

	private final PaperLibraryService library;
	private final PaperApiClient paperApiClient;

	public SuggestionService(PaperLibraryService library, PaperApiClient paperApiClient) {
		this.library = library;
		this.paperApiClient = paperApiClient;
	}

	public List<SuggestionDto> suggest(int limitPerKind) {
		Map<String, String> savedTitles = new LinkedHashMap<>();
		library.list(null, null, null).forEach(paper -> savedTitles.put(paper.paperId(), paper.title()));
		if (savedTitles.size() < MIN_LINKS) {
			return List.of();
		}
		List<String> savedIds = savedTitles.keySet().stream().limit(MAX_SAVED_PAPERS).toList();

		Map<String, Set<String>> citedBySaved = new HashMap<>();
		paperApiClient.getReferenceIds(savedIds).forEach((saved, references) -> {
			for (String reference : references) {
				citedBySaved.computeIfAbsent(reference, id -> new LinkedHashSet<>()).add(saved);
			}
		});

		Map<String, Set<String>> citesSaved = new HashMap<>();
		LocalDate since = LocalDate.now().minusYears(RECENT_YEARS);
		paperApiClient.getCitingReferenceIds(savedIds, since).forEach((citing, references) -> {
			Set<String> links = new LinkedHashSet<>(references);
			links.retainAll(savedTitles.keySet());
			citesSaved.put(citing, links);
		});

		List<SuggestionDto> suggestions = new ArrayList<>(rank(citedBySaved, savedTitles, Kind.FOUNDATION, limitPerKind));
		Set<String> alreadySuggested = new LinkedHashSet<>();
		suggestions.forEach(suggestion -> alreadySuggested.add(suggestion.paper().id()));
		citesSaved.keySet().removeAll(alreadySuggested);
		suggestions.addAll(rank(citesSaved, savedTitles, Kind.RECENT, limitPerKind));
		return List.copyOf(suggestions);
	}

	private List<SuggestionDto> rank(
			Map<String, Set<String>> linksByPaper, Map<String, String> savedTitles, Kind kind, int limit) {
		List<String> candidates = linksByPaper.entrySet().stream()
				.filter(entry -> entry.getValue().size() >= MIN_LINKS && !savedTitles.containsKey(entry.getKey()))
				.sorted(Comparator.<Map.Entry<String, Set<String>>>comparingInt(entry -> entry.getValue().size())
						.reversed()
						.thenComparing(Map.Entry::getKey))
				.limit(CANDIDATES_COMPARED)
				.map(Map.Entry::getKey)
				.toList();
		Comparator<PaperSummaryDto> order = kind == Kind.FOUNDATION
				? Comparator.comparingDouble(paper -> score(linksByPaper.get(paper.id()).size(), paper.citationCount()))
				// New papers have had little time to be cited, so being cited already is a good sign.
				: Comparator.<PaperSummaryDto>comparingInt(paper -> linksByPaper.get(paper.id()).size())
						.thenComparingInt(PaperSummaryDto::citationCount);
		return paperApiClient.getPapers(candidates).stream()
				.sorted(order.reversed())
				.limit(limit)
				.map(paper -> new SuggestionDto(paper, kind, linksByPaper.get(paper.id()).stream()
						.map(id -> new LinkedPaper(id, savedTitles.get(id)))
						.toList()))
				.toList();
	}

	/**
	 * Links to the library count most. Fame counts against a paper: one that everybody cites, such as a common
	 * tool or optimiser, says little about this library in particular.
	 */
	static double score(int links, int citationCount) {
		return links / Math.log10(100.0 + citationCount);
	}
}
