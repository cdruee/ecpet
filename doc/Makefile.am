
EXTRA_DIST =
CLEANFILES = 

if HAVE_MKDOCS

# seen at https://gitlab.xiph.org/ePirat/icecast-server/commit/d30d192bca3289e99b2e8f90354ee4169bc4f327

EXTRA_DIST += \
	html/mkdocs.yml \
	html/docs/*.md \
	html/docs/img/*


directory = $(srcdir)/html/site

mkdocs.stamp:
	cd html && $(MKDOCS) build -d "../$(directory)"
	echo STAMP > mkdocs.stamp

CLEANFILES += mkdocs.stamp

install-data-local:
	echo FIXMEFIXMEFIXME
	exit
	$(INSTALL) -d "$(directory)" "$(docdir)"

uninstall-local:
	( cd "$(directory)"; find . -type f -print0) | (cd "$(docdir)"; xargs -0 rm )

all-local: mkdocs.stamp

clean-local:
	rm -rf "$(directory)"
	
endif

if HAVE_PDFLATEX

MANNAME = ec-pet_manual

dist_doc_DATA = $(MANNAME).pdf

EXTRA_DIST += $(MANNAME).bib

CLEANFILES += $(MANNAME).pdf $(MANNAME).log $(MANNAME).idx $(MANNAME).out \
 $(MANNAME).toc $(MANNAME).aux $(MANNAME).bbl

latex.stamp:
	for f in html/docs/*.md; do \
	  pandoc -r markdown -w latex -o $$(basename $$f .md).tex $$f ; \
	done
	cp -pr html/docs/img ./
	echo STAMP > latex.stamp

CLEANFILES += latex.stamp img/*

SUFFIXES: .tex
.tex.pdf:
	$(PDFLATEX) $*
	$(BIBTEX) $*
	$(PDFLATEX) $*
	$(PDFLATEX) $*

$(MANNAME).pdf: $(MANNAME).tex latex.stamp

endif
