

if HAVE_PDFLATEX

dist_doc_DATA = ec-frame-manual.pdf


MANNAME = ec-frame-manual

CLEANFILES = $(MANNAME).pdf $(MANNAME).log $(MANNAME).idx $(MANNAME).out \
 $(MANNAME).toc $(MANNAME).aux $(MANNAME).bbl

SUFFIXES: .tex

.tex.pdf:
	$(PDFLATEX) $*
	$(BIBTEX) $*
	$(PDFLATEX) $*
	$(PDFLATEX) $*

endif
