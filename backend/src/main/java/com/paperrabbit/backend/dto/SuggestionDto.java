package com.paperrabbit.backend.dto;

import java.util.List;

/** A paper missing from the library, and the saved papers that point to it. */
public record SuggestionDto(
		PaperSummaryDto paper,
		Kind kind,
		List<LinkedPaper> because) {

	public enum Kind {
		/** Cited by several saved papers. */
		FOUNDATION,
		/** Recent, and cites several saved papers. */
		RECENT
	}

	public record LinkedPaper(String paperId, String title) {
	}
}
