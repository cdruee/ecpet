#!/bin/bash
awk '{
  if ( $0 ~ "\\\\section.*") {
    print
    gsub("\\\\section{","",$0)
    gsub("}.*","",$0)
    gsub("[^a-zA-Z0-9]","-",$0)
    s=tolower($0)
    outfile="sect-"s".tex"
  }else{
    if (outfile!=""){
      if ($0 ~ "bibliography") {$0=""}
      gsub("\\\\end\{document\}","",$0)
      gsub ("\\\\mbox\{\\\\dots\}","...",$00)
      gsub ("\\\\mbox\{\\\\vdots\}",".\n.\n.",$00)
      print >outfile
    }
  } }' ec-pet_manual.tex

for t in sect-*tex ; do
  echo "converting $t"
  pandoc  -r latex -w markdown $t > html/docs/${t/.tex/.md}
done

pandoc -t markdown_strict --filter=pandoc-citeproc --standalone html/mybib.md -o html/docs/sect-references.md

#rm sect*tex  
