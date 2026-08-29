MAIN ?= main
LATEX ?= xelatex
BIBTEX ?= bibtex
DIFF ?= HEAD^
OUT_DIR ?= latex.out
LATEXRUN ?= bin/latexrun
TEXINPUTS_PATH ?= .:$(OUT_DIR):sty:

CODE_SRC := $(filter-out %.tex,$(wildcard code/*))
CODE_TEX := $(addsuffix .tex,$(CODE_SRC))
FIGS := $(patsubst %.svg,%.pdf,$(wildcard fig/*.svg))
ODGS := $(patsubst %.odg,%.pdf,$(wildcard fig/*.odg))

rwildcard = $(foreach d,$(wildcard $1*),$(call rwildcard,$d/,$2)) $(filter $(subst *,%,$2),$(wildcard $1$2))
PLOT := $(patsubst %.gp,%.tex,$(call rwildcard,data/,*.gp))
DEPS := code/fmt.tex $(CODE_TEX) $(FIGS) $(ODGS) $(PLOT)
LTEX := --latex-cmd="$(LATEX)" --latex-args="-synctex=1 -interaction=nonstopmode -shell-escape"
BTEX := --bibtex-cmd="$(BIBTEX)" --bibtex-args="-min-crossrefs=99"

all: $(DEPS) ## generate the dissertation pdf
	@TEXINPUTS="$(TEXINPUTS_PATH)" $(LATEXRUN) -O $(OUT_DIR) $(LTEX) $(BTEX) $(MAIN).tex
	@if [ -f "$(OUT_DIR)/$(MAIN).synctex.gz" ]; then cp "$(OUT_DIR)/$(MAIN).synctex.gz" .; fi

latexmk: $(DEPS) ## generate the pdf with latexmk
	latexmk -xelatex -shell-escape -interaction=nonstopmode $(MAIN).tex

diff: $(DEPS) ## generate a diff-highlighted pdf against DIFF
	@bin/diff.sh $(DIFF)

help: ## print help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-10s\033[0m %s\n", $$1, $$2}'

rev.tex: FORCE ## generate revision metadata used by paper-template-style papers
	@printf '\\gdef\\therev{%s}\n\\gdef\\thedate{%s}\n' \
	   "$(shell git rev-parse --short HEAD 2>/dev/null || echo unknown)" \
	   "$(shell git log -1 --format='%ci' HEAD 2>/dev/null || date '+%Y-%m-%d %H:%M:%S %z')" > $@

code/%.tex: code/% ## build highlighted tex code from source code
	pygmentize -P tabsize=4 -P mathescape -f latex $^ | bin/mark.py > $@

code/fmt.tex: ## generate pygments color table
	pygmentize -f latex -S default > $@

fig/%.pdf: fig/%.svg ## generate pdf from svg
	bin/svg2pdf.sh ${CURDIR}/$^ ${CURDIR}/$@

fig/%.pdf: fig/%.odg ## generate pdf from LibreOffice Draw
	bin/odg2pdf.sh $^ $@

data/%.tex: data/%.gp ## generate plot
	OUT=$@ TARGET=paper-epslatex gnuplot $<

data/%.pdf: data/%.py ## generate plot
	python3 $^

draft: rev.tex $(DEPS) ## generate pdf with draft metadata
	@printf '\\newcommand*{\\DRAFT}{}\n' >> rev.tex
	@TEXINPUTS="$(TEXINPUTS_PATH)" $(LATEXRUN) -O $(OUT_DIR) $(LTEX) $(BTEX) $(MAIN).tex

watermark: rev.tex $(DEPS) ## generate pdf with a draft watermark
	@printf '\\usepackage[firstpage]{draftwatermark}\n' >> rev.tex
	@TEXINPUTS="$(TEXINPUTS_PATH)" $(LATEXRUN) -O $(OUT_DIR) $(LTEX) $(BTEX) $(MAIN).tex

spell: ## run spell and typo checks on tex sources
	@for i in $(MAIN).tex chap/*.tex fig/*.tex; do [ -f "$$i" ] && bin/aspell.sh tex "$$i"; done
	@for i in $(MAIN).tex chap/*.tex; do [ -f "$$i" ] && bin/double.pl "$$i"; done
	@for i in $(MAIN).tex chap/*.tex; do [ -f "$$i" ] && bin/abbrv.pl "$$i"; done
	@bin/hyphens.sh $(MAIN).tex chap/*.tex

bib: all ## export bibliography entries used in the pdf
	bibexport $(OUT_DIR)/$(MAIN).aux

clean: ## clean generated latex files
	@$(LATEXRUN) -O $(OUT_DIR) --clean-all
	@rm -f $(MAIN).synctex.gz $(MAIN).aux $(MAIN).bbl $(MAIN).blg $(MAIN).log $(MAIN).out $(MAIN).toc $(MAIN).lof $(MAIN).lot
	@rm -f chap/*.aux

distclean: clean ## clean generated helper files too
	@rm -f code/*.tex
	@find data -name "*.tex" -delete
	@find data -name "*.eps" -delete
	@find data -name "*converted-to*" -delete
	@rm -rf _minted_$(MAIN) $(OUT_DIR)

.PHONY: all latexmk help FORCE draft clean spell distclean bib diff watermark
