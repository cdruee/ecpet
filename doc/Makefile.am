
EXTRA_DIST =
CLEANFILES = 
MANNAME = ec-pet_manual

if HAVE_PDFLATEX

dist_doc_DATA = $(MANNAME).pdf

EXTRA_DIST += $(MANNAME).bib

CLEANFILES += $(MANNAME).pdf $(MANNAME).log $(MANNAME).idx $(MANNAME).out \
 $(MANNAME).toc $(MANNAME).aux $(MANNAME).bbl

SUFFIXES: .tex
.tex.pdf:
	$(PDFLATEX) $*
	$(BIBTEX) $*
	$(PDFLATEX) $*
	$(PDFLATEX) $*

$(MANNAME).pdf: $(MANNAME).tex #latex.stamp

endif

if HAVE_MKDOCS

# seen at https://gitlab.xiph.org/ePirat/icecast-server/commit/d30d192bca3289e99b2e8f90354ee4169bc4f327

EXTRA_DIST += \
	html/mkdocs.yml \
	html/docs/*.md \
	html/docs/img/*


directory = $(srcdir)/html/site

mkdocs.stamp: $(MANNAME).tex
	./tex2mkdocs.sh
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

