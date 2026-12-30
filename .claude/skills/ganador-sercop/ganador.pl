#!/usr/bin/env perl
# Trae del portal del SERCOP el estado de las ínfimas cerradas del usuario, los proveedores que participaron
# y quién ganó y a qué precios: si la entidad publicó la orden de compra, deja su parte útil en un .txt para que Claude la lea;
# si no, busca la factura.
# Uso: perl ganador.pl <bandeja.txt> <carpeta de salida> [CODIGO ...]
#   bandeja.txt: lo que guarda db_list (colección bandeja, as_file). Con códigos, revisa esos aunque no les toque.
# Escribe un archivo por proceso revisado y una línea por cada uno: ruta | ifVersion | archivo | resultado. Si hay orden por leer, agrega «LEER: archivo».
use strict; use warnings; use utf8;
use JSON::PP; use Unicode::Normalize; use Encode; use Time::Local;
binmode STDOUT, ':encoding(UTF-8)';
my ($BJ, $OUT, @SOLO) = @ARGV; die "Uso: perl ganador.pl bandeja.txt carpeta [codigos]\n" unless $BJ && $OUT;
mkdir $OUT unless -d $OUT;
my ($MIN, $CADA, $TOPE, $MAX) = (7, 7, 90, 8); my $PRIMEROS = 3;     # días para la 1.ª consulta, entre consultas, para dejar de buscar; procesos por vez
my $B = 'https://www.compraspublicas.gob.ec/ProcesoContratacion/compras';
my $J = JSON::PP->new->utf8->canonical; my $ahora = time;
my $dia = sub { my @t = localtime(shift); sprintf '%04d-%02d-%02d', $t[5]+1900, $t[4]+1, $t[3] };
my $iso = do { my @t = gmtime($ahora); sprintf '%04d-%02d-%02dT%02d:%02d:%02d.000Z', $t[5]+1900, $t[4]+1, @t[3,2,1,0] };
sub dias { my $s = shift // ''; $s =~ /^(\d{4})-(\d\d)-(\d\d)/ or return; ($ahora - timelocal(0,0,12,$3,$2-1,$1)) / 86400 }
sub n { my $s = NFD(shift // ''); $s =~ s/\p{Mn}//g; $s = uc $s; $s =~ s/[^A-Z0-9]+/ /g; $s =~ s/^ | $//g; $s }
sub limpia { my $s = shift // ''; $s =~ s/%([0-9A-Fa-f]{2})/chr hex $1/ge; $s =~ s/&amp;/&/g; $s =~ s/\s+/ /g; $s =~ s/^ | $//g; $s }
sub pide { my @a = @_; select undef, undef, undef, 1.5;
  open my $h, '-|', 'curl', '-s', '-m', '90', '-A', 'Mozilla/5.0', @a or return ''; binmode $h; local $/; my $r = <$h>; close $h; $r // '' }
my %NADA = map { $_ => 1 } qw(ADQUI CONTR SERVI PARA CON LOS LAS DEL POR QUE UNA PROVI COMPR INSUM MATER PRODU VARIO DIFER GOBIE MUNIC PARRO CANTO PROYE INSTI UNIDA PRESE USO TIPO MINIS DIREC AREAS CENTR ATENC DESAR NECES INFIM CUANT ORDEN PAGO FACTU);
sub pal { my %w; for (split ' ', n(join ' ', @_)) { next if length($_) < 4 && !/^[A-Z]*\d/; my $k = substr $_, 0, 5; $w{$k} = 1 unless $NADA{$k} || /^\d+$/ } \%w }

sub entidad { my $e = shift; my ($mejor, @r) = ('');
  # el buscador de entidades distingue tildes: se usa el tramo más largo sin ellas
  for (split /\s*\S*[^\x20-\x7e]\S*\s*/, $e) { $mejor = $_ if length > length $mejor }
  $mejor =~ s/^.*?(.{1,50})$/$1/ if length $mejor > 50; $mejor =~ s/^\S*\s// if length $mejor == 50; return unless length $mejor > 4;
  my $h = decode('latin1', pide("$B/PC/buscarEntidad.cpe?op=0", '--data-urlencode', "txtEmpresa=$mejor", '-d', 'op=0'));
  my $u = eval { decode('UTF-8', encode('latin1', $h), 1) }; $h = $u if defined $u;
  while ($h =~ /SetSelectedItem\((\d+),\s*'([^']*)'/g) { push @r, $1 if n($2) eq n($e) } $#r = 2 if @r > 3; @r }

sub consulta { my ($accion, $id, $desde, $num, $pag) = @_;
  my $r = pide('-D', '-', '-o', "$OUT/x.tmp", "$B/servicio/interfazWeb.php", '--data-urlencode', "txtNroFactInfima=$num", '-d', "__class=TcomInfima&__action=$accion&cmbEntidad=$id&txtEntidadContratante=&txtIdProducto=&txtObsInfima=&txtCodTipoCompraTab=176&txtCodTipoCompra=&txtMes=0&txtAnio=0&f_inicio=$desde&f_fin=" . $dia->($ahora) . "&count=&paginaActual=$pag&estado=&trx=");
  return unless $r =~ m{^HTTP/\S+ 200}m; my ($x) = $r =~ /^X-JSON: *\((.*)\)\s*$/mi; $x ? eval { $J->decode($x) } : [] }
sub facturas { my ($id, $desde) = @_; my @f;
  for my $p (0 .. 14) { my $l = consulta('buscarInfimaxEntidad', $id, $desde, '', $p * 20); return unless defined $l; last unless ref $l eq 'ARRAY' && @$l; $_->{ent} = $id for @$l; push @f, @$l; last if @$l < 20 } \@f }
# Las páginas de una consulta larga vienen desordenadas (repiten y omiten filas): se pide la factura sola, hasta juntar todas sus filas.
sub completa { my ($id, $desde, $x) = @_; my %u; my $c = consulta('buscarInfimaxEntidadCount', $id, $desde, $x->{n}, 0); my $n = ref $c eq 'HASH' ? $c->{count} || 0 : 0; $n = 300 if $n > 300;
  for my $v (1 .. 3) { for (my $p = 0; $p < $n; $p += 20) { my $l = consulta('buscarInfimaxEntidad', $id, $desde, $x->{n}, $p); next unless ref $l eq 'ARRAY'; for my $y (@$l) { delete $y->{nu}; $u{ $J->encode($y) } = $y } } last if keys %u >= $n }
  my @l = grep { $_->{r} eq $x->{r} && $_->{n} eq $x->{n} } map { $u{$_} } sort keys %u; return ([@l], keys %u < $n) if @l; ([$x], 1) }

sub nom { my $s = shift // ''; $s =~ s/&#0*39;/'/g; $s =~ s/&quot;/"/g; limpia($s) }
# «ARCHIVO QUE CORRESPONDE A LA ORDEN DE COMPRA EMITIDA»: baja los archivos nuevos y deja en un .txt los artículos de la ínfima y la parte útil del documento.
sub orden { my ($t, $d, $cod, $vistos) = @_; my ($s) = $t =~ m{ORDEN DE COMPRA EMITIDA(.*?)(?:>Proveedores<|$)}si or return; my (@leer, $k);
  while ($s =~ m{<td>\s*([^<]*?)\s*</td>(?:(?!</tr>).)*?(ExeGENBajarArchivoGeneral\.cpe\?Archivo=[^"' >]+)}sg) {
    my ($nombre, $u) = (nom($1), $2); next if $vistos->{$nombre} || ++$k > 3; $u =~ s/&amp;/&/g;
    my $f = "$OUT/$cod-orden$k"; unlink "$f.pdf", "$f.txt"; pide('-L', '-o', "$f.bin", "$B/GE/$u"); next unless -s "$f.bin";
    open my $h, '<:raw', "$f.bin" or next; read $h, my $m, 8; close $h; next if $m =~ /^\s*</;
    my $ext = $m =~ /^%PDF/ ? 'pdf' : $m =~ /^PK/ ? 'zip' : $m =~ /^\xff\xd8/ ? 'jpg' : $m =~ /^\x89PNG/ ? 'png' : 'bin'; rename "$f.bin", "$f.$ext" if $ext ne 'bin';
    my $x = ''; if ($ext eq 'pdf') { system('pdftotext', '-layout', '-enc', 'UTF-8', "$f.pdf", "$f.tmp"); if (open my $q, '<:encoding(UTF-8)', "$f.tmp") { local $/; $x = <$q> // ''; close $q } unlink "$f.tmp" }
    my @l; for (split /\r?\n|\f/, $x) { s/\s{3,}/ | /g; s/^[ |]+|[ |]+$//g; push @l, $_ if /\w/ }
    my ($fin) = grep { $l[$_] =~ /^\W*(?:SUB\s*)?TOTAL\b|\|\s*(?:SUB\s*)?TOTAL\s*(?:\||:|\$|$)/ } reverse 0 .. ($#l > 260 ? 260 : $#l); my $txt = join "\n", @l[0 .. (defined $fin ? ($fin + 4 > $#l ? $#l : $fin + 4) : $#l)];
    $txt = substr $txt, 0, defined $fin ? 14000 : 3500;
    my $esp = ($d->{anexosLeidos} || {})->{items} || []; my $de = @$esp ? 'esp' : 'por'; my $it = @$esp ? $esp : ($d->{detalle} || {})->{items} || []; my $n = 0;
    open my $o, '>:encoding(UTF-8)', "$f.txt" or next; print $o "INFIMA $cod | archivo: $nombre | de: $de\nARTICULOS (n | descripcion | unidad | cantidad)\n";
    print $o ++$n, ' | ', substr(limpia($_->{descripcion}), 0, 140), ' | ', $_->{unidad} // '', ' | ', $_->{cantidad} // '', "\n" for grep { length $txt <= 80 || $txt =~ /UNITARIO|TOTAL/i } @$it;
    print $o "\nDOCUMENTO\n", length $txt > 80 ? $txt : "(sin texto: es un escaneo u otro formato; abre $f.$ext)", "\n"; close $o; push @leer, "$f.txt" }
  @leer }

my @c; open my $h, '<:raw', $BJ or die "No se pudo abrir $BJ\n";
while (<$h>) { next unless /^\{/; my $x = eval { $J->decode($_) } or next; my $d = $x->{data}; next unless ref $d eq 'HASH' && $d->{codigo} && $d->{enlace};
  my $pasado = dias($d->{limite}); next unless defined $pasado; my $r = $d->{resultado} || {};
  if (@SOLO) { next unless grep { $_ eq $d->{codigo} } @SOLO }
  else { next unless grep { ($_->{estado} // '') =~ /^(aplicar|interesa)$/ } values %{ $d->{porNegocio} || {} };
    next if $pasado < 0.5 || $pasado > $TOPE || @{ $r->{ganadores} || [] } || grep { ($_->{tipo} // '') =~ /^(orden|sin_compra)$/ } @{ $r->{ordenes} || [] }; my $v = dias($r->{revisado});
    # recién cerrada y aún sin finalizar: cada día; hasta los 45 días, cada 3; después, cada semana
    my $espera = ($r->{estado} // '') !~ /^Finalizada/i && $pasado < 14 ? 1 : $pasado < 45 ? $PRIMEROS : $CADA; next if defined $v && $v < $espera - 0.6 }
  push @c, { d => $d, v => $x->{version}, p => $pasado } }
@c = sort { ($a->{d}{resultado}{revisado} // '') cmp ($b->{d}{resultado}{revisado} // '') || $a->{p} <=> $b->{p} } @c; $#c = $MAX - 1 if @c > $MAX && !@SOLO;
print "Nada que revisar\n" unless @c;
for my $c (@c) { my ($d, $cod) = ($c->{d}, $c->{d}{codigo});
  next unless $cod =~ /^[A-Za-z0-9-]+$/ && $d->{enlace} =~ m{^https://www\.compraspublicas\.gob\.ec/};
  my $t = decode('UTF-8', pide($d->{enlace})); if ($t !~ /Estado de la necesidad/) { print "$cod | el portal no respondió\n"; next }
  my ($est) = $t =~ m{Estado de la necesidad(.*?)Objeto de compra}s; $est //= ''; $est =~ s/<[^>]*>/ /g; $est = limpia($est); $est =~ s/^[:\s]+//; $est = substr $est, 0, 40;
  my (%par, @par); if ($t =~ m{>Proveedores<(.*?)</table>}s) { my $s = $1; while ($s =~ m{<td>([^<]*)</td>\s*<td>([^<]+)</td>\s*</tr>}g) { my ($u, $z) = ($1, $2); $u = limpia($u); $z = limpia($z); $par{ n($z) } = $u; push @par, { ruc => $u, nombre => $z } if @par < 40 } }
  my $ord = ($d->{resultado} || {})->{ordenes} || []; my @leer = orden($t, $d, $cod, { map { ($_->{archivo} // '') => 1 } @$ord });
  my $pronto = @leer || $c->{p} < $MIN && !@SOLO; my @id = $pronto ? () : entidad($d->{entidad} // ''); my @g; my $nota = '';
  if ($pronto) { $nota = @leer ? 'hay archivo de la orden de compra' : 'todavía es pronto para la factura' }
  elsif (!@id) { $nota = 'no se ubicó la entidad en el buscador de facturas' }
  else { my ($lim) = $d->{limite} =~ /^(\S+)/; my $tope = $dia->($ahora - 179 * 86400); $lim = $tope if $lim lt $tope;
    my $f = []; for my $id (@id) { my $q = facturas($id, $lim); if (!$q) { undef $f; last } push @$f, @$q } if (!$f) { print "$cod | el portal no respondió\n"; next }
    my @it = @{ ($d->{anexosLeidos} || {})->{items} || [] }; push @it, @{ ($d->{detalle} || {})->{items} || [] };
    my $quiero = pal($d->{objeto}, map { $_->{descripcion} } @it); my %cant = map { ($_->{cantidad} || 0) + 0 => 1 } grep { ($_->{cantidad} || 0) > 1 } @it;
    my %g; for my $x (@$f) { my $k = n(limpia($x->{r})) . '|' . n($x->{n}); push @{ $g{$k} }, $x }
    my $cn = n($cod); my @s;
    # palabras que la entidad repite en casi todas sus compras: no distinguen una de otra
    my (%df, $ng); for my $k (keys %g) { $ng++; my $w = pal(map { $_->{co} } @{ $g{$k} }); $df{$_}++ for keys %$w } my %comun = map { $_ => 1 } grep { $ng >= 8 && $df{$_} / $ng > 0.3 } keys %df;
    for my $k (sort keys %g) { my @l = @{ $g{$k} }; my ($pr) = split /\|/, $k; my $seg = grep { index(n("$_->{j} $_->{co}"), $cn) >= 0 } @l;
      my $otra = grep { my $q = n("$_->{j} $_->{co}"); $q =~ /\bNIC \d{13} \d{4} \d+/ && index($q, $cn) < 0 } @l; next if $otra && !$seg;
      next if !$seg && grep { $_->{f} le substr($d->{limite}, 0, 10) } @l;   # nadie factura el mismo día del cierre
      my ($ok, $q, $cq) = (0, 0, 0); for my $x (@l) { my $w = pal($x->{co}); my @w = grep { !$comun{$_} } keys %$w; next unless @w; my $m = grep { $quiero->{$_} } @w; $ok++ if $m / @w >= 0.5 || ($m >= 4 && $m / @w >= 0.35); my $ca = ($x->{ca} || 0) + 0; if ($cant{$ca}) { $q++ } elsif ($ca > 1 && ($x->{t} || 0) != 1) { $cq++ } }
      next if !$seg && $cq && !$q && %cant;   # ninguna cantidad cuadra con lo pedido
      my $es = grep { $_ eq $pr || (length $pr > 14 && index($_, substr $pr, 0, 22) == 0) } keys %par;
      push @s, { c => $seg ? 3 : ($es && $ok * 2 >= @l) ? ($q ? 2 : 1) : 0, l => \@l, pr => $pr } }
    my $mx = 0; $mx = $_->{c} > $mx ? $_->{c} : $mx for @s;
    if ($mx) { my (%y, %pc); for my $x (grep { $_->{c} == $mx } @s) { my ($l, $falta) = completa($x->{l}[0]{ent}, $lim, $x->{l}[0]); $pc{ $x->{pr} } = 1 if $falta; push @{ $y{ $x->{pr} } }, @$l }
      for my $k (sort keys %y) { my (@i, $tot); my $fe = ''; for my $x (@{ $y{$k} }) { my ($ca, $u) = (($x->{ca} || 0) + 0, ($x->{t} || 0) + 0); $tot += $ca * $u; $fe = $x->{f} if $x->{f} gt $fe;
          push @i, { producto => substr(limpia($x->{co}), 0, 200), cantidad => $ca, unitario => $u, factura => limpia($x->{n}) } if @i < 150 }
        my ($ruc) = map { $par{$_} } grep { index($_, substr $k, 0, 22) == 0 } keys %par;
        push @g, { proveedor => limpia($y{$k}[0]{r}), ruc => $ruc // '', certeza => $mx == 3 ? 'segura' : 'probable', fecha => $fe, total => sprintf('%.2f', $tot) + 0, items => \@i, ($pc{$k} ? (parcial => JSON::PP::true) : ()) } } } }
  my $a = "$OUT/$cod.json"; open my $o, '>:raw', $a or die "No se pudo escribir $a\n"; print $o $J->encode({ resultado => { revisado => $iso, estado => $est, participantes => \@par, ganadores => \@g, (@$ord ? (ordenes => $ord) : ()) } }); close $o;
  print "bandeja/$cod | $c->{v} | $a | $est, " . @par . ' participantes, ', (@g ? join('; ', map { "$_->{proveedor} \$$_->{total} ($_->{certeza}, " . @{ $_->{items} } . " productos)" } @g) : $nota || 'todavía sin factura publicada'), (map { " | LEER: $_" } @leer), "\n" }
unlink "$OUT/x.tmp";
