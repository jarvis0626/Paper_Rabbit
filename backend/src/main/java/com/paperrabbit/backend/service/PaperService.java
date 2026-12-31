package com.paperrabbit.backend.service;

import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.paperrabbit.backend.dto.CitationGraphDto;
import com.paperrabbit.backend.dto.CitationGraphEdgeDto;
import com.paperrabbit.backend.dto.CitationGraphNodeDto;
import com.paperrabbit.backend.dto.PageResponse;
import com.paperrabbit.backend.dto.PaperDetailsDto;
import com.paperrabbit.backend.dto.PaperSummaryDto;
import com.paperrabbit.backend.exception.UpstreamServiceException;
import com.paperrabbit.backend.graph.CitationGraphStore;

@Service
public class PaperService {

	private static final Logger log = LoggerFactory.getLogger(PaperService.class);
	private static final int MAX_REFERENCES_COMPARED = 100;
	private static final Pattern OPENALEX_WORK_ID = Pattern.compile("W\\d{1,20}");

	private final PaperApiClient paperApiClient;
	private final CitationGraphStore citationGraphStore;

	public PaperService(PaperApiClient paperApiClient) {
		this(paperApiClient, graph -> { });
	}

	@Autowired
	public PaperService(PaperApiClient paperApiClient, CitationGraphStore citationGraphStore) {
		this.paperApiClient = paperApiClient;
		this.citationGraphStore = citationGraphStore;
	}

	public PageResponse<PaperSummaryDto> search(
			String query, String mode, int page, int pageSize) {
		return paperApiClient.search(query.strip(), SearchMode.from(mode), page, pageSize);
	}

	public PaperDetailsDto getPaper(String paperId) {
		return paperApiClient.getPaper(normalizePaperId(paperId));
	}

	public List<PaperSummaryDto> getRelatedPapers(String paperId, int limit) {
		return paperApiClient.getRelatedPapers(normalizePaperId(paperId), limit);
	}

	public PageResponse<PaperSummaryDto> getReferences(String paperId, int page, int pageSize) {
		return paperApiClient.getReferences(normalizePaperId(paperId), page, pageSize);
	}

	public PageResponse<PaperSummaryDto> getCitations(String paperId, int page, int pageSize) {
		return paperApiClient.getCitations(normalizePaperId(paperId), page, pageSize);
	}

	public CitationGraphDto getCitationGraph(String paperId, int referenceLimit, int citationLimit) {
		String normalizedId = normalizePaperId(paperId);
		PaperDetailsDto root = paperApiClient.getPaper(normalizedId);
		// OpenAlex lists references in no useful order, so look at more than fit and keep the most cited.
		List<PaperSummaryDto> references = paperApiClient.getPapers(root.referencedWorkIds().stream()
						.limit(MAX_REFERENCES_COMPARED)
						.toList()).stream()
				.sorted(Comparator.comparingInt(PaperSummaryDto::citationCount).reversed())
				.limit(referenceLimit)
				.toList();
		PageResponse<PaperSummaryDto> citations = paperApiClient.getCitations(
				normalizedId, 1, citationLimit);

		Map<String, CitationGraphNodeDto> nodes = new LinkedHashMap<>();
		Set<CitationGraphEdgeDto> edges = new LinkedHashSet<>();
		nodes.put(root.id(), CitationGraphNodeDto.root(root));

		for (PaperSummaryDto reference : references) {
			if (!reference.id().equals(root.id())) {
				nodes.putIfAbsent(reference.id(), CitationGraphNodeDto.related(reference, "reference"));
				edges.add(new CitationGraphEdgeDto(root.id(), reference.id(), "cites"));
			}
		}
		for (PaperSummaryDto citation : citations.items()) {
			if (!citation.id().equals(root.id())) {
				nodes.putIfAbsent(citation.id(), CitationGraphNodeDto.related(citation, "citation"));
				edges.add(new CitationGraphEdgeDto(citation.id(), root.id(), "cites"));
			}
		}

		edges.addAll(linksBetween(nodes.keySet(), normalizedId));

		CitationGraphDto graph = new CitationGraphDto(
				root.id(), List.copyOf(nodes.values()), List.copyOf(edges),
				root.referencedWorkIds().size() > references.size() || citations.hasNext());
		try {
			citationGraphStore.save(graph);
		} catch (RuntimeException exception) {
			log.warn("Citation graph persistence failed for {}. Live graph remains available: {}",
					normalizedId, exception.getMessage());
		}
		return graph;
	}

	/** Citations among the neighbours themselves, which show the clusters around the focus paper. */
	private Set<CitationGraphEdgeDto> linksBetween(Set<String> paperIds, String rootId) {
		Set<CitationGraphEdgeDto> links = new LinkedHashSet<>();
		try {
			paperApiClient.getReferenceIds(List.copyOf(paperIds)).forEach((source, targets) -> {
				for (String target : targets) {
					if (paperIds.contains(target) && !source.equals(target)) {
						links.add(new CitationGraphEdgeDto(source, target, "cites"));
					}
				}
			});
		} catch (UpstreamServiceException exception) {
			log.warn("Links between the neighbours of {} are unavailable: {}", rootId, exception.getMessage());
		}
		return links;
	}

	private String normalizePaperId(String paperId) {
		String normalized = paperId == null ? "" : paperId.strip().toUpperCase(Locale.ROOT);
		if (!OPENALEX_WORK_ID.matcher(normalized).matches()) {
			throw new IllegalArgumentException("Paper ID must be a valid OpenAlex work ID such as W2741809807.");
		}
		return normalized;
	}
}
