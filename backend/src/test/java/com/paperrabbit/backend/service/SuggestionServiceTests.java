package com.paperrabbit.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Stream;

import org.junit.jupiter.api.Test;

import com.paperrabbit.backend.dto.LibraryPaperDto;
import com.paperrabbit.backend.dto.PaperSummaryDto;
import com.paperrabbit.backend.dto.SuggestionDto;
import com.paperrabbit.backend.dto.SuggestionDto.Kind;
import com.paperrabbit.backend.library.ReadingStatus;

class SuggestionServiceTests {

	private final PaperLibraryService library = mock(PaperLibraryService.class);
	private final PaperApiClient client = mock(PaperApiClient.class);
	private final SuggestionService service = new SuggestionService(library, client);

	@Test
	void suggestsWhatSeveralSavedPapersPointToAndSaysWhy() {
		save("W1", "W2", "W3");
		when(client.getReferenceIds(List.of("W1", "W2", "W3"))).thenReturn(Map.of(
				"W1", List.of("W10", "W11", "W12", "W2"),
				"W2", List.of("W10", "W11"),
				"W3", List.of("W10", "W11", "W2")));
		when(client.getCitingReferenceIds(anyList(), any())).thenReturn(Map.of(
				"W20", List.of("W1", "W3", "W77"),
				"W21", List.of("W1", "W77"),
				"W10", List.of("W1", "W2")));
		Map<String, Integer> citations = Map.of("W10", 200_000, "W11", 50, "W20", 4);
		when(client.getPapers(anyList())).thenAnswer(call -> call.<List<String>>getArgument(0).stream()
				.map(id -> summary(id, citations.get(id))).toList());

		List<SuggestionDto> suggestions = service.suggest(10);

		// W2 is saved, W12 and W21 have one link only, W10 is not repeated, and famous W10 ranks below W11.
		assertThat(suggestions).extracting(suggestion -> suggestion.paper().id()).containsExactly("W11", "W10", "W20");
		assertThat(suggestions).extracting(SuggestionDto::kind)
				.containsExactly(Kind.FOUNDATION, Kind.FOUNDATION, Kind.RECENT);
		assertThat(suggestions.get(2).because()).extracting(SuggestionDto.LinkedPaper::title)
				.containsExactly("Title W1", "Title W3");
	}

	@Test
	void needsTwoSavedPapers() {
		save("W1");
		assertThat(service.suggest(10)).isEmpty();
		verifyNoInteractions(client);
	}

	private void save(String... ids) {
		when(library.list(null, null, null)).thenReturn(Stream.of(ids)
				.map(id -> new LibraryPaperDto(null, id, "Title " + id, List.of(), 2024, null, 0, null,
						ReadingStatus.TO_READ, null, Set.of(), null, null))
				.toList());
	}

	private static PaperSummaryDto summary(String id, int citationCount) {
		return new PaperSummaryDto(id, "Title " + id, List.of(), 2024, null, citationCount, null, null, null,
				List.of(), false);
	}
}
