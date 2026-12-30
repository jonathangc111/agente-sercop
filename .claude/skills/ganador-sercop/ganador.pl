#!/usr/bin/env perl
# Trae del portal del SERCOP el estado de las ínfimas cerradas del usuario, los proveedores que participaron
# y quién ganó y a qué precios: si la entidad publicó la orden de compra, deja su parte útil en un .txt para que Claude la lea;
# si no, busca la factura.
# Uso: perl ganador.pl <bandeja.txt> <carpeta de salida> [CODIGO ...]
#      perl ganador.pl --historicas <historicas.txt> <historicasRes.txt> <carpeta de salida> [minutos]
#      perl ganador.pl --unir <carpeta de salida>      (suma a los resultados lo que Claude leyó: ordenes.json)
#   bandeja.txt: lo que guarda db_list (colección bandeja, as_file). Con códigos, revisa esos aunque no les toque.
# Escribe un archivo por proceso revisado y una línea por cada uno: ruta | ifVersion | archivo | resultado. Si hay orden por leer, agrega «LEER: archivo».
use strict; use warnings; use utf8;
use JSON::PP; use Unicode::Normalize; use Encode; use Time::Local;
binmode STDOUT, ':encoding(UTF-8)';
my $MODO = @ARGV && $ARGV[0] =~ /^--(historicas|unir)$/ ? $1 : ''; shift @ARGV if $MODO;
my ($BJ, $RES, $OUT, @SOLO) = $MODO eq 'historicas' ? @ARGV : $MODO eq 'unir' ? ('-', '', @ARGV) : ($ARGV[0], '', @ARGV[1 .. $#ARGV]);
die "Uso: mira el comienzo de este archivo\n" unless $BJ && $OUT;
mkdir $OUT unless -d $OUT;
my ($MIN, $CADA, $TOPE, $MAX) = (7, 7, 90, 8); my $PRIMEROS = 3;     # días para la 1.ª consulta, entre consultas, para dejar de buscar; procesos por vez
my $B = 'https://www.compraspublicas.gob.ec/ProcesoContratacion/compras';
my $J = JSON::PP->new->utf8->canonical; my $ahora = time; my $FIN; my $MAXLEER = 99; my $leidas = 0;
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
  my $r = pide('-D', '-', '-o', "$OUT/x.tmp", "$B/servicio/interfazWeb.php", '--data-urlencode', "txtNroFactInfima=$num", '-d', "__class=TcomInfima&__action=$accion&cmbEntidad=$id&txtEntidadContratante=&txtIdProducto=&txtObsInfima=&txtCodTipoCompraTab=176&txtCodTipoCompra=&txtMes=0&txtAnio=0&f_inicio=$desde&f_fin=" . ($FIN // $dia->($ahora)) . "&count=&paginaActual=$pag&estado=&trx=");
  return unless $r =~ m{^HTTP/\S+ 200}m; my ($x) = $r =~ /^X-JSON: *\((.*)\)\s*$/mi; $x ? eval { $J->decode($x) } : [] }
sub facturas { my ($id, $desde) = @_; my @f;
  for my $p (0 .. 14) { my $l = consulta('buscarInfimaxEntidad', $id, $desde, '', $p * 20); return unless defined $l; last unless ref $l eq 'ARRAY' && @$l; $_->{ent} = $id for @$l; push @f, @$l; last if @$l < 20 } \@f }
# Las páginas de una consulta larga vienen desordenadas (repiten y omiten filas): se pide la factura sola, hasta juntar todas sus filas.
sub completa { my ($id, $desde, $x) = @_; my %u; my $c = consulta('buscarInfimaxEntidadCount', $id, $desde, $x->{n}, 0); my $n = ref $c eq 'HASH' ? $c->{count} || 0 : 0; $n = 300 if $n > 300;
  for my $v (1 .. 3) { for (my $p = 0; $p < $n; $p += 20) { my $l = consulta('buscarInfimaxEntidad', $id, $desde, $x->{n}, $p); next unless ref $l eq 'ARRAY'; for my $y (@$l) { delete $y->{nu}; $u{ $J->encode($y) } = $y } } last if keys %u >= $n }
  my @l = grep { $_->{r} eq $x->{r} && $_->{n} eq $x->{n} } map { $u{$_} } sort keys %u; return ([@l], keys %u < $n) if @l; ([$x], 1) }

# Números de un documento: 1,216.00 · 1.561,88 · 0,148750 · 10.500 (puede ser diez mil quinientos o diez y medio: se devuelven las dos lecturas)
sub nums { my $t = shift; $t =~ s/\s//g; $t =~ s/[.,]+$//; my %v; if ($t =~ /^\d+$/) { $v{$t + 0} = 1 }
  $v{ $t =~ tr/,//dr + 0 } = 1 if $t =~ /^\d{1,3}(,\d{3})*(\.\d+)?$/ || $t =~ /^\d+\.\d+$/; if ($t =~ /^\d{1,3}(\.\d{3})*(,\d+)?$/ || $t =~ /^\d+,\d+$/) { my $u = $t =~ tr/.//dr; $u =~ tr/,/./; $v{ $u + 0 } = 1 } keys %v }
# Lee la tabla de una orden de compra sin ayuda. Solo la acepta si cada fila cumple cantidad x unitario = total y la suma es el subtotal; si no, devuelve nada y la lee Claude.
sub tabla { my ($raw, $lay, $d, $cod, $par) = @_; my $ini = $raw =~ /UNITARIO/i ? $-[0] : return; my $z = substr $raw, $ini; my $N = qr/\d[\d.,]*(?:(?<=[.,])\s\d{2,6})?/;
  my (@f, $sum, $ult); $sum = 0; $ult = 0; pos($z) = 0; my $ok = 0;
  while ($z =~ /(?<![\d.,])($N)\s*(?:USD|US)?\s*\$?\s*($N)\s*(?:USD|US)?\s*\$?\s*($N)(?![\d])/g) { my ($a, $b, $c, $s0, $e) = ($1, $2, $3, $-[0], $+[0]); my $e1 = $+[1]; my @h;
    for my $q (nums($a)) { for my $u (nums($b)) { for my $t (nums($c)) { push @h, [$q, $u, $t] if $q > 0 && $u > 0 && $t > 0 && abs($q * $u - $t) <= 0.0201 } } }
    if (!@h) { pos($z) = $e1; next } return if @h > 1; last if @f && $s0 - $ult > 2500;
    my $x = substr $z, $ult, $s0 - $ult; $ult = $e; push @f, { x => $x, q => $h[0][0], u => $h[0][1], t => $h[0][2] }; $sum += $h[0][2];
    my $sig = substr $z, $e, 160; if (!($sig =~ /^\D{0,40}\d{0,3}\s*\d{6,}/) && $sig =~ /^[^\d]*($N)/) { if (grep { abs($_ - $sum) <= 0.0201 } nums($1)) { my $r = substr $z, $e, 3000; $ok = 1; last unless $r =~ /^\s*(?:SUBTOTAL[^\d]*)?$N\s+\d{1,3}\s+\d{6,}/ } } }
  return unless $ok && @f; $f[0]{x} =~ s/^.*?(?:TOTAL|MEDIDA)\b//is;
  my $dig = $raw =~ s/(?<=\d)[ ](?=\d)//gr; my ($ent) = $cod =~ /-(\d{13})-/; my @p = grep { length $_->{ruc} >= 10 && index("$dig $lay", $_->{ruc}) >= 0 } @$par; my ($prov, $ruc);
  if (@p == 1) { ($prov, $ruc) = @{ $p[0] }{qw(nombre ruc)} } elsif (!@p) { my %r = map { $_ => 1 } grep { $_ ne ($ent // '') } $lay =~ /RUC\s*:?\s*#?\s*(\d{13})/gi; return unless keys %r == 1; ($ruc) = keys %r;
    ($prov) = $lay =~ /PROVEEDOR\s*:?\s*([^\n]*?)(?:\s{2,}|PROFORMA|RUC|\n)/i; return unless $prov && length $prov > 5 } else { return }
  my %MES = (ENERO => 1, FEBRERO => 2, MARZO => 3, ABRIL => 4, MAYO => 5, JUNIO => 6, JULIO => 7, AGOSTO => 8, SEPTIEMBRE => 9, SETIEMBRE => 9, OCTUBRE => 10, NOVIEMBRE => 11, DICIEMBRE => 12); my $fe = ''; my $lim = substr $d->{limite}, 0, 10;
  while ($lay =~ m{(\d{1,2})\s*[/-]\s*(\d{1,2})\s*[/-]\s*(\d{4})|(\d{1,2})\s*,?\s*(?:de\s+)?([a-z]{4,10})\s+(?:de\s+|del\s+)?(\d{4})|(\d{4})-(\d\d)-(\d\d)}gi) { my @g = $1 ? ($3, $2, $1) : $4 ? ($6, $MES{ uc $5 } || 0, $4) : ($7, $8, $9); next unless $g[1] >= 1 && $g[1] <= 12; my $x = sprintf '%04d-%02d-%02d', @g; if ($x ge $lim && $x le $dia->($ahora)) { $fe = $x; last } }
  my $esp = ($d->{anexosLeidos} || {})->{items} || []; my $it = @$esp ? $esp : ($d->{detalle} || {})->{items} || []; my (@i, @w); my @a = map { pal($_->{descripcion}) } @$it;
  for my $f (@f) { my $x = limpia($f->{x}); my ($un) = $x =~ /\s((?:unidad(?:es)?|und?s?|u|paquetes?|paq|cajas?|cj|frascos?|fco|galon(?:es)?|gal[oó]n|gl|litros?|lt?|metros?|m[23]?|rollos?|baldes?|canecas?|kits?|juegos?|pares|par|fundas?|resmas?|tubos?|sobres?|bolsas?|global|kg|kilos?|gramos?|gr|ampollas?|sets?|botellas?|servicios?|mes(?:es)?|docenas?)\.?)$/i; $x =~ s/\s\S+$// if $un; $x =~ s/^\s*(?:\d{1,3}\s+)?(?:\d{7,13}\s+)?//; $x =~ s/\(De conformidad a lo presentado.*?\)//gi; push @w, pal($x); push @i, { n => undef, descripcion => substr(limpia($x), 0, 140), unidad => $un // '', cantidad => $f->{q}, unitario => $f->{u} } }
  my $sim = sub { my ($x, $y) = @_; my $m = grep { $y->{$_} } keys %$x; my $l = keys(%$x) < keys(%$y) ? keys %$x : keys %$y; $l ? $m / $l : 0 };
  my $igual = @i == @$it ? grep { $sim->($w[$_], $a[$_]) >= 0.4 } 0 .. $#i : 0;
  if (@i == 1 && @$it == 1) { $i[0]{n} = 1 } elsif ($igual && $igual >= 0.8 * @i) { for (0 .. $#i) { $i[$_]{n} = $_ + 1 if $sim->($w[$_], $a[$_]) >= 0.4 || $i[$_]{cantidad} == ($it->[$_]{cantidad} || 0) } }
  else { my (@c, %x, %y); for my $j (0 .. $#i) { for my $k (0 .. $#$it) { my $v = $sim->($w[$j], $a[$k]); push @c, [$v + ($i[$j]{cantidad} == ($it->[$k]{cantidad} || 0) ? 0.3 : 0), $j, $k] if $v >= 0.5 } }
    for my $q (sort { $b->[0] <=> $a->[0] } @c) { my ($v, $j, $k) = @$q; next if $x{$j} || $y{$k}; next if grep { $_ != $q && $_->[0] == $v && (($_->[1] == $j && !$y{ $_->[2] }) || ($_->[2] == $k && !$x{ $_->[1] })) } @c; $x{$j} = $y{$k} = 1; $i[$j]{n} = $k + 1 } }
  return { tipo => 'orden', fecha => $fe, proveedor => limpia($prov), ruc => $ruc, total => sprintf('%.2f', $sum) + 0, de => @$esp ? 'esp' : 'por', items => \@i, auto => JSON::PP::true } }

sub nom { my $s = shift // ''; $s =~ s/&#0*39;/'/g; $s =~ s/&quot;/"/g; limpia($s) }
# «ARCHIVO QUE CORRESPONDE A LA ORDEN DE COMPRA EMITIDA»: baja los archivos nuevos y deja en un .txt los artículos de la ínfima y la parte útil del documento.
sub orden { my ($t, $d, $cod, $vistos, $par) = @_; my @auto; my ($s) = $t =~ m{ORDEN DE COMPRA EMITIDA(.*?)(?:>Proveedores<|$)}si or return (0, [], []); my (@leer, $k); my $hay = 0;
  while ($s =~ m{<td>\s*([^<]*?)\s*</td>(?:(?!</tr>).)*?(ExeGENBajarArchivoGeneral\.cpe\?Archivo=[^"' >]+)}sg) {
    my ($nombre, $u) = (nom($1), $2); next if $vistos->{$nombre} || ++$k > 3; if ($leidas >= $MAXLEER) { $hay = 1; next } $u =~ s/&amp;/&/g;
    my $f = "$OUT/$cod-orden$k"; unlink "$f.pdf", "$f.txt"; pide('-L', '-o', "$f.bin", "$B/GE/$u"); next unless -s "$f.bin";
    open my $h, '<:raw', "$f.bin" or next; read $h, my $m, 8; close $h; next if $m =~ /^\s*</;
    my $ext = $m =~ /^%PDF/ ? 'pdf' : $m =~ /^PK/ ? 'zip' : $m =~ /^\xff\xd8/ ? 'jpg' : $m =~ /^\x89PNG/ ? 'png' : 'bin'; rename "$f.bin", "$f.$ext" if $ext ne 'bin';
    my $x = ''; if ($ext eq 'pdf') { my $raw = ''; for my $m ('-layout', '-raw') { system('pdftotext', $m, '-enc', 'UTF-8', "$f.pdf", "$f.tmp"); if (open my $q, '<:encoding(UTF-8)', "$f.tmp") { local $/; my $y = <$q> // ''; close $q; $m eq '-raw' ? $raw = $y : ($x = $y) } unlink "$f.tmp" }
      if ($raw =~ /UNITARIO/i) { my $o = eval { tabla($raw, $x, $d, $cod, $par || []) }; if ($o) { push @auto, { %$o, archivo => $nombre }; unlink "$f.pdf"; next }
        my ($cab) = $x =~ /^(.*?UNITARIO)/is; my $tab = substr $raw, index(uc $raw, 'UNITARIO'); $x = ($cab // '') . "\nTABLA\n$tab" } }
    if ($nombre =~ /desiert/i && $x !~ /UNITARIO/i) { push @auto, { tipo => 'sin_compra', archivo => $nombre, motivo => 'La entidad la declaró desierta.', auto => JSON::PP::true }; unlink "$f.$ext"; next }
    my @l; for (split /\r?\n|\f/, $x) { s/\s{3,}/ | /g; s/^[ |]+|[ |]+$//g; push @l, $_ if /\w/ }
    my ($fin) = grep { $l[$_] =~ /^\W*(?:SUB\s*)?TOTAL\b|\|\s*(?:SUB\s*)?TOTAL\s*(?:\||:|\$|$)/ } reverse 0 .. ($#l > 260 ? 260 : $#l); my $txt = join "\n", @l[0 .. (defined $fin ? ($fin + 4 > $#l ? $#l : $fin + 4) : $#l)];
    $txt = substr $txt, 0, defined $fin ? 14000 : 3500;
    my $esp = ($d->{anexosLeidos} || {})->{items} || []; my $de = @$esp ? 'esp' : 'por'; my $it = @$esp ? $esp : ($d->{detalle} || {})->{items} || []; my $n = 0;
    open my $o, '>:encoding(UTF-8)', "$f.txt" or next; $hay = 1; $leidas++; print $o "INFIMA $cod | archivo: $nombre | de: $de\nARTICULOS (n | descripcion | unidad | cantidad)\n";
    print $o ++$n, ' | ', substr(limpia($_->{descripcion}), 0, 140), ' | ', $_->{unidad} // '', ' | ', $_->{cantidad} // '', "\n" for grep { length $txt <= 80 || $txt =~ /UNITARIO|TOTAL/i } @$it;
    print $o "\nDOCUMENTO\n", length $txt > 80 ? $txt : "(sin texto: es un escaneo u otro formato; abre $f.$ext)", "\n"; close $o; push @leer, "$f.txt" }
  ($hay, \@leer, \@auto) }

# Con la página de una ínfima cerrada: estado, participantes, orden de compra (.txt por leer) y, si $con, el ganador según las facturas.
sub mira { my ($d, $cod, $t, $con) = @_;
  my ($est) = $t =~ m{Estado de la necesidad(.*?)Objeto de compra}s; $est //= ''; $est =~ s/<[^>]*>/ /g; $est = limpia($est); $est =~ s/^[:\s]+//; $est = substr $est, 0, 40;
  my (%par, @par); if ($t =~ m{>Proveedores<(.*?)</table>}s) { my $s = $1; while ($s =~ m{<td>([^<]*)</td>\s*<td>([^<]+)</td>\s*</tr>}g) { my ($u, $z) = ($1, $2); $u = limpia($u); $z = limpia($z); $par{ n($z) } = $u; push @par, { ruc => $u, nombre => $z } if @par < 40 } }
  my $ord = ($d->{resultado} || {})->{ordenes} || []; my ($hay, $leer, $auto) = orden($t, $d, $cod, { map { ($_->{archivo} // '') => 1 } @$ord }, \@par); my @leer = @$leer; $ord = [@$ord, @$auto];
  my $sabe = grep { $_->{tipo} ne 'otro' } @$ord; my $pronto = $hay || $sabe || !$con; my @id = $pronto ? () : entidad($d->{entidad} // ''); my @g; my $nota = '';
  if ($pronto) { $nota = $sabe ? join('; ', map { $_->{tipo} eq 'orden' ? "$_->{proveedor} \$$_->{total} (orden de compra, " . @{ $_->{items} } . ' productos)' : "sin compra: $_->{motivo}" } grep { $_->{tipo} ne 'otro' } @$ord) : $hay ? 'hay archivo de la orden de compra' : 'todavía es pronto para la factura' }
  elsif (!@id) { $nota = 'no se ubicó la entidad en el buscador de facturas' }
  else { my ($lim) = $d->{limite} =~ /^(\S+)/; my ($y, $m, $q) = split /-/, $lim; my $fin = timelocal(0, 0, 12, $q, $m - 1, $y) + 179 * 86400; $FIN = $fin < $ahora ? $dia->($fin) : undef;
    my $f = []; for my $id (@id) { my $q = facturas($id, $lim); if (!$q) { undef $f; last } push @$f, @$q } return unless $f;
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
  numera(\@g, $d) if @g;
  { est => $est, par => \@par, ord => $ord, g => \@g, nota => $nota, leer => \@leer, hay => $hay } }
# Une cada producto facturado con el artículo de la ínfima: la misma cantidad y palabras en común, sin empates.
sub numera { my ($g, $d) = @_; my $esp = ($d->{anexosLeidos} || {})->{items} || []; my $it = @$esp ? $esp : ($d->{detalle} || {})->{items} || []; my (@p, %uso);
  for my $x (@$g) { $x->{de} = @$esp ? 'esp' : 'por'; for my $i (@{ $x->{items} }) { my $w = pal($i->{producto}); my $solo = @$it == 1 && @{ $x->{items} } == 1;
      for my $k (0 .. $#$it) { next unless ($it->[$k]{cantidad} || 0) == ($i->{cantidad} || -1); my $v = pal($it->[$k]{descripcion}); my $m = grep { $v->{$_} } keys %$w; my $pt = $solo ? 1 : %$w ? $m / keys %$w : 0; push @p, [$pt, $i, $k + 1] if $pt >= 0.5 } } }
  my %h; for my $q (sort { $b->[0] <=> $a->[0] } @p) { my ($pt, $i, $k) = @$q; next if $h{$i} || $uso{$k}; next if grep { $_ != $q && $_->[0] == $pt && (($_->[1] == $i && !$uso{ $_->[2] }) || ($_->[2] == $k && !$h{ $_->[1] })) } @p; $h{$i} = $uso{$k} = 1; $i->{n} = $k } }

sub lee { my $f = shift; my @l; open my $h, '<:raw', $f or die "No se pudo abrir $f\n"; while (<$h>) { next unless /^\{/; my $x = eval { $J->decode($_) } or next; push @l, $x if ref $x->{data} eq 'HASH' } @l }
sub graba { my ($f, $x) = @_; open my $o, '>:raw', $f or die "No se pudo escribir $f\n"; print $o $J->encode($x); close $o }

# --unir: ordenes.json = [{codigo, tipo, archivo, …}] que escribió Claude
if ($MODO eq 'unir') { open my $h, '<:raw', "$OUT/ordenes.json" or die "Falta $OUT/ordenes.json\n"; local $/; my $l = eval { $J->decode(<$h>) }; close $h; die "ordenes.json no es una lista JSON válida\n" unless ref $l eq 'ARRAY';
  my $k = 0; for my $f (glob "\"$OUT\"/*.json") { next if $f =~ m{/ordenes\.json$}; open my $q, '<:raw', $f or next; my $x = $J->decode(<$q>); close $q; my ($cod) = $f =~ m{([^/]+)\.json$}; my $c = 0;
    for my $o (@$l) { my $r = $x->{res} ? $x->{res}{ $o->{codigo} } : $cod eq $o->{codigo} ? $x->{resultado} : undef; next unless $r; my %e = %$o; delete $e{codigo};
      $r->{ordenes} = [ (grep { ($_->{archivo} // '') ne ($e{archivo} // '') } @{ $r->{ordenes} || [] }), \%e ]; delete $r->{porLeer}; $c++; $k++ } graba($f, $x) if $c }
  print "Unidas $k de " . @$l . "\n"; exit }

# --historicas: códigos que el usuario cargó en «Consultas Históricas». Primero estado y participantes de todos; después, las facturas.
if ($MODO eq 'historicas') { my $hasta = time + 60 * ($SOLO[0] || 8); $MAXLEER = 12; my (%doc, %ver, @cola, %toca); my %tot = (total => 0, listas => 0);
  for my $x (lee($RES)) { my $d = $x->{data}; $doc{"$d->{lote}-$d->{k}"} = $d; $ver{"$d->{lote}-$d->{k}"} = $x->{version} }
  my $falta = sub { my $r = shift; return 1 unless $r; return 0 if $r->{noExiste}; my $p = dias($r->{limite}) // 999; my $v = dias($r->{revisado}) // 999; my ($l) = ($r->{limite} // '') =~ /^(\S+ \S+)/;
    if ($r->{abierta}) { my ($y, $m, $q, $h, $i) = ($l // '') =~ /^(\d+)-(\d+)-(\d+) (\d+):(\d+)/ or return 0; return $ahora > timelocal(0, $i, $h, $q, $m - 1, $y > 2037 ? 2037 : $y) ? 1 : 0 }
    return 1 if $r->{porLeer}; return 0 if @{ $r->{ganadores} || [] } || grep { ($_->{tipo} // '') ne 'otro' } @{ $r->{ordenes} || [] };
    return 2 if !$r->{facturas} && $p >= $MIN; return $p < $TOPE && $v > $CADA - 0.6 ? 2 : 0 };
  for my $x (lee($BJ)) { my $d = $x->{data}; my $lote = $x->{id}; next unless $lote && $lote =~ /^[\w-]+$/ && ref $d->{codigos} eq 'ARRAY'; my $i = 0;
    for my $cod (@{ $d->{codigos} }) { my $k = int($i++ / 5); next unless $cod =~ /^[A-Z]+-\d{10,13}-\d{4}-\d+$/; $tot{total}++; my $id = "$lote-$k"; $doc{$id} ||= { negocio => $d->{negocio}, lote => $lote, k => $k, res => {} }; push @{ $doc{$id}{_c} }, $cod;
      my $f = $falta->($doc{$id}{res}{$cod}); push @cola, [$f, $id, $cod] if $f } }
  my $pend = @cola; my $h = 0; @cola = sort { $a->[0] <=> $b->[0] } @cola;   # el orden de carga se conserva dentro de cada fase
  while (my $q = shift @cola) { last if time > $hasta; my ($fase, $id, $cod) = @$q; my $r = $doc{$id}{res}{$cod}; my $x;
    if (!$r || $r->{abierta}) { my $ok = 1; for my $st (476, 384) { my $j = eval { $J->decode(pide("$B/NCO/NCORetornaRegistros.cpe?lot=1", '--data-urlencode', "sSearch_1=$cod", '-d', "sSearch_5=$st&iDisplayStart=0&iDisplayLength=10&iSortCol_0=2&sSortDir_0=desc&iSortingCols=1")) };
        if (ref $j ne 'HASH') { $ok = 0; last } ($x) = grep { ($_->{codigo_contratacion} // '') eq $cod } @{ $j->{data} || [] }; last if $x }
      if (!$ok) { print "$cod | el portal no respondió\n"; next } $toca{$id} = 1;
      if (!$x) { $doc{$id}{res}{$cod} = { noExiste => JSON::PP::true, revisado => $iso }; $h++; next }
      my ($u) = ($x->{url} // '') =~ /href=\.\.([^>\s]+)/; $r = { objeto => substr(limpia($x->{objeto_contratacion}), 0, 400), entidad => limpia($x->{razon_social}), provincia => limpia($x->{provincia}), canton => limpia($x->{canton}), publicado => $x->{fecha_publicacion}, limite => $x->{fecha_limite_propuesta}, estado => $x->{estado}, enlace => $u ? "$B$u" : '' } }
    my $t = $r->{enlace} ? eval { decode('UTF-8', pide($r->{enlace})) } // '' : ''; if ($t !~ /Estado de la necesidad/) { print "$cod | el portal no respondió\n"; next } $toca{$id} = 1; $h++;
    if (!$r->{items}) { my @i; while ($t =~ m{multiline-text[^>]*>([^<]*)</td>\s*<td>([^<]*)</td>\s*<td>([\d.,]+)</td>}g) { my ($a, $b, $c) = ($1, $2, $3); $c =~ s/,//g; push @i, { descripcion => substr(nom($a), 0, 160), unidad => limpia($b), cantidad => $c + 0 } if @i < 100 } $r->{items} = \@i }
    my ($y, $mo, $di, $ho, $mi) = $r->{limite} =~ /^(\d+)-(\d+)-(\d+) (\d+):(\d+)/; my $ab = $y && $r->{estado} !~ /^Finalizada/i && timelocal(0, $mi, $ho, $di, $mo - 1, $y > 2037 ? 2037 : $y) > $ahora;
    $r->{revisado} = $iso; $doc{$id}{res}{$cod} = $r; if ($ab) { $r->{abierta} = JSON::PP::true; next } delete $r->{abierta};
    my $d = { %$r, detalle => { items => $r->{items} }, resultado => { ordenes => $r->{ordenes} || [] } }; my $m = mira($d, $cod, $t, $fase == 2);
    if (!$m) { print "$cod | el portal no respondió al buscar la factura\n"; next } $r->{estado} = $m->{est} if $m->{est}; $r->{participantes} = $m->{par}; $r->{ganadores} = $m->{g}; $r->{ordenes} = $m->{ord} if @{ $m->{ord} }; if ($m->{hay}) { $r->{porLeer} = JSON::PP::true } else { delete $r->{porLeer} }
    $r->{facturas} = $iso if $fase == 2 && !$m->{hay}; print "LEER: $_\n" for @{ $m->{leer} };
    push @cola, [2, $id, $cod] if $fase == 1 && !$m->{hay} && $falta->($r) == 2 }
  # una misma factura «probable» en dos ínfimas de la entidad: no se sabe de cuál es, así que no se afirma de ninguna
  my %f; for my $id (keys %doc) { my $R = $doc{$id}{res}; for my $c (keys %$R) { push @{ $f{ join '|', n($R->{$c}{entidad}), n($_->{proveedor}), $_->{fecha} // '', $_->{total} // '' }{$c} }, [$id, $_] for grep { $_->{certeza} eq 'probable' } @{ $R->{$c}{ganadores} || [] } } }
  for my $k (grep { keys %{ $f{$_} } > 1 } keys %f) { for my $c (keys %{ $f{$k} }) { for (@{ $f{$k}{$c} }) { my ($id, $g) = @$_; my $r = $doc{$id}{res}{$c}; $r->{ganadores} = [ grep { $_ != $g } @{ $r->{ganadores} } ]; $r->{facturas} ||= $iso; $toca{$id} = 1 } } }
  my ($sin, $fac) = (0, 0); for my $id (keys %doc) { my $d = $doc{$id}; for (@{ $d->{_c} || [] }) { $_ = $d->{res}{$_} or next; $tot{listas}++; $fac++ if ($falta->($_) || 0) == 2 } } $sin = $tot{total} - $tot{listas}; $sin = 0 if $sin < 0;
  for my $id (sort keys %toca) { delete $doc{$id}{_c}; graba("$OUT/$id.json", $doc{$id}); print "historicasRes/$id | " . ($ver{$id} // 'nuevo') . " | $OUT/$id.json\n" }
  unlink "$OUT/x.tmp"; print $pend ? "Consultas: $h. Faltan $sin por consultar y $fac por buscar en facturas.\n" : "Nada que revisar\n"; exit }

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
  my $m = mira($d, $cod, $t, $c->{p} >= $MIN || @SOLO); if (!$m) { print "$cod | el portal no respondió\n"; next }
  my ($est, $nota, $ord, @par, @g, @leer) = @$m{qw(est nota ord)}; @par = @{ $m->{par} }; @g = @{ $m->{g} }; @leer = @{ $m->{leer} };
  my $a = "$OUT/$cod.json"; open my $o, '>:raw', $a or die "No se pudo escribir $a\n"; print $o $J->encode({ resultado => { revisado => $iso, estado => $est, participantes => \@par, ganadores => \@g, (@$ord ? (ordenes => $ord) : ()) } }); close $o;
  print "bandeja/$cod | $c->{v} | $a | $est, " . @par . ' participantes, ', (@g ? join('; ', map { "$_->{proveedor} \$$_->{total} ($_->{certeza}, " . @{ $_->{items} } . " productos)" } @g) : $nota || 'todavía sin factura publicada'), (map { " | LEER: $_" } @leer), "\n" }
unlink "$OUT/x.tmp";
