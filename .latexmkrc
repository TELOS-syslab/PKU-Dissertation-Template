$pdf_mode = 5;
$xelatex = 'xelatex -shell-escape -interaction=nonstopmode %O %S';
$bibtex = 'bibtex -min-crossrefs=99 %O %B';

push @cus_dep_list, "svg pdf 0 svg2pdf";
push @cus_dep_list, "gp tex 0 gp2tex";
push @cus_dep_list, "plt tex 0 gp2tex";

sub svg2pdf {
  system("bin/svg2pdf.sh $_[0].svg $_[0].pdf");
}

sub gp2tex {
  system("gnuplot $_[0].gp");
}
