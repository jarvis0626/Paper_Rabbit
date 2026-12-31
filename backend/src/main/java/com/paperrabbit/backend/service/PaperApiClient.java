package com.paperrabbit.backend.service;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

import com.paperrabbit.backend.dto.PageResponse;
import com.paperrabbit.backend.dto.PaperDetailsDto;
import com.paperrabbit.backend.dto.PaperSummaryDto;

public interface PaperApiClient {

	PageResponse<PaperSummaryDto> search(String query, SearchMode mode, int page, int pageSize);

	PaperDetailsDto getPaper(String paperId);

	List<PaperSummaryDto> getRelatedPapers(String paperId, int limit);

	List<PaperSummaryDto> getPapers(List<String> paperIds);

	PageResponse<PaperSummaryDto> getReferences(String paperId, int page, int pageSize);

	PageResponse<PaperSummaryDto> getCitations(String paperId, int page, int pageSize);

	/** The works each paper cites, by paper ID. Papers the source does not know are left out. */
	Map<String, List<String>> getReferenceIds(List<String> paperIds);

	/** The most-cited works published since a date that cite any of these papers, with everything they cite. */
	Map<String, List<String>> getCitingReferenceIds(List<String> paperIds, LocalDate since);
}
