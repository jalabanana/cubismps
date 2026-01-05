# Cubismps - Rotating wireframe cube in PowerShell console
# By jalabanana 2025
# Works best in Windows Terminal / PowerShell 7+
# Ctrl+C to stop

$ErrorActionPreference = "Stop"

# ANSI
$ESC = [char]27
function Hide-Cursor { Write-Host "$ESC[?25l" -NoNewline }
function Show-Cursor { Write-Host "$ESC[?25h" -NoNewline }
function Clear-Screen { Write-Host "$ESC[2J$ESC[H" -NoNewline }
function Home { Write-Host "$ESC[H" -NoNewline }

# A strongly typed 3D vector avoids Object[] surprises entirely
class Vec3 {
  [double]$X
  [double]$Y
  [double]$Z
  Vec3([double]$x, [double]$y, [double]$z) { $this.X=$x; $this.Y=$y; $this.Z=$z }
}

function RotX([Vec3]$v, [double]$a) {
  $ca=[math]::Cos($a); $sa=[math]::Sin($a)
  return [Vec3]::new($v.X, $v.Y*$ca - $v.Z*$sa, $v.Y*$sa + $v.Z*$ca)
}
function RotY([Vec3]$v, [double]$a) {
  $ca=[math]::Cos($a); $sa=[math]::Sin($a)
  return [Vec3]::new($v.X*$ca + $v.Z*$sa, $v.Y, -$v.X*$sa + $v.Z*$ca)
}
function RotZ([Vec3]$v, [double]$a) {
  $ca=[math]::Cos($a); $sa=[math]::Sin($a)
  return [Vec3]::new($v.X*$ca - $v.Y*$sa, $v.X*$sa + $v.Y*$ca, $v.Z)
}

function Project([Vec3]$v, [int]$w, [int]$h, [double]$scale, [double]$camDist) {
  $z2 = $v.Z + $camDist
  if ($z2 -le 0.1) { $z2 = 0.1 }
  $px = ($v.X / $z2) * $scale + ($w/2.0)
  $py = (-$v.Y / $z2) * $scale + ($h/2.0)
  return @([int][math]::Round($px), [int][math]::Round($py))
}

function Draw-Line([char[][]]$buf, [int]$w, [int]$h, [int]$x0, [int]$y0, [int]$x1, [int]$y1, [char]$ch) {
  $dx=[math]::Abs($x1-$x0); $sx=if($x0 -lt $x1){1}else{-1}
  $dy=-[math]::Abs($y1-$y0); $sy=if($y0 -lt $y1){1}else{-1}
  $err=$dx+$dy
  while($true){
    if($x0 -ge 0 -and $x0 -lt $w -and $y0 -ge 0 -and $y0 -lt $h){ $buf[$y0][$x0]=$ch }
    if($x0 -eq $x1 -and $y0 -eq $y1){ break }
    $e2=2*$err
    if($e2 -ge $dy){ $err+=$dy; $x0+=$sx }
    if($e2 -le $dx){ $err+=$dx; $y0+=$sy }
  }
}

# Model
$verts = @(
  [Vec3]::new(-1,-1,-1), [Vec3]::new( 1,-1,-1), [Vec3]::new( 1, 1,-1), [Vec3]::new(-1, 1,-1),
  [Vec3]::new(-1,-1, 1), [Vec3]::new( 1,-1, 1), [Vec3]::new( 1, 1, 1), [Vec3]::new(-1, 1, 1)
)
$edges = @(
  @(0,1),@(1,2),@(2,3),@(3,0),
  @(4,5),@(5,6),@(6,7),@(7,4),
  @(0,4),@(1,5),@(2,6),@(3,7)
)

Hide-Cursor
try {
  Clear-Screen
  $ax=0.0; $ay=0.0; $az=0.0
  $scale=38.0; $camDist=4.0
  $frameMs=33

  while($true){
    $w=[math]::Max(40,[console]::WindowWidth)
    $h=[math]::Max(20,[console]::WindowHeight)

    $buf = for($y=0;$y -lt $h;$y++){ ,([char[]](" " * $w)) }

    $p2d = @()
    foreach($v in $verts){
      $r = RotX $v $ax
      $r = RotY $r $ay
      $r = RotZ $r $az
      $p2d += ,(Project $r $w $h $scale $camDist)
    }

    foreach($e in $edges){
      $i0=$e[0]; $i1=$e[1]
      Draw-Line $buf $w $h $p2d[$i0][0] $p2d[$i0][1] $p2d[$i1][0] $p2d[$i1][1] ([char]"#")
    }

    $label=" Rotating Cube | Ctrl+C to stop "
    for($i=0;$i -lt [math]::Min($label.Length,$w);$i++){ $buf[0][$i]=$label[$i] }

    Home
    $sb = New-Object System.Text.StringBuilder
    for($y=0;$y -lt $h;$y++){
      [void]$sb.Append($buf[$y])
      if($y -lt $h-1){ [void]$sb.Append("`n") }
    }
    Write-Host $sb.ToString() -NoNewline

    $ax+=0.045; $ay+=0.032; $az+=0.020
    Start-Sleep -Milliseconds $frameMs
  }
}
finally {
  Show-Cursor
  Write-Host "`n"
}
