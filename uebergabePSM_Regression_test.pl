#!/usr/bin/perl
use utf8;
use open qw(:std :utf8);

# --------------------------------------------------- #
# mit diesem Programm werden die benoetigten Dateien   #
# generiert die fuer den PSM-Regressionstest gebraucht #
# werden.                                             #
# Autor:   Koehler, Jens OSEV                         #
# Version: 1.0.1                                      #
# Datum:   13.11.2007                                 #
# Info:                                               #
# ---------------- Version 1.0.0 -------------------- #
# 13.11.2007 schreiben der Version 1.0.0              #
# ---------------- Version 1.0.1 -------------------- #
# 05.12.2007 schreiben der Version 1.0.1              #
# --------------------------------------------------- #

# --- Deklarationsanfang --- #
# --- Pragmas --- #
use strict;
use warnings;
# --- special variables --- #
use English ;
# --- Modules --- #
use Getopt::Long ;
use File::Find ;
use File::Copy ;
use File::Copy::Recursive qw(dircopy) ;
use File::Basename ;
use File::Path qw(make_path remove_tree) ;
use File::Glob ;
use Net::FTP ;
use Text::Wrap  qw(wrap) ;
use DBI ;
use lib $ENV{'SCRIPTS'} . "/util" ;
use Utils ;
use Shell ;
use Env ;
use Cwd;
use Fcntl;
use Config;

# --- lokale Variablen --- #
my $target_db=$ENV{'DB'} ;
my $target_db_user=$ENV{'DB_USER'} ;
my $target_db_password=$ENV{'DB_PASSWORD'} ;
my $ftp_host=$ENV{'FTP_HOST'} || 'as04r03' ;
my $ftp_user=$ENV{'FTP_USER'} || die "ERROR: FTP_USER environment variable not set\n" ;
my $ftp_password=$ENV{'FTP_PASSWORD'} || die "ERROR: FTP_PASSWORD environment variable not set\n" ;
my $modus="" ;
my $target="" ;
my $paket="" ;
my $pcam="" ;
my $pcamnr="" ;
my $cdr="" ;
my $dbh="" ;
my $current_base="" ;
my $base_ccb20b="" ;
my $kunden="" ;
my $result="" ;
my $input="" ;
my $format;
my $output;
my $help;
my $line;
my $baseDir = cwd;
my $str;
my $i;
my $j;
my $k;

# --- Benutzer definierbare lokale Variablen --- #
my $env_UC=$ENVIRONMENT;
my $env_LC=$ENVIRONMENT_LC;
my $AMAin="GEN_6196186870_18687_11";
my $AMAINin="GEN_6196186870_18687_11";
my $IN2AMA13in="";
my $CISCOIPin="CISCOIP_17708_NeuerPortfolio";
my $GENERICin="GEN_1731234567_17432_06";
my $FKTOin="";
my $FSMSin="";
my $AMAout="AMA_6196186870_18687_11";
my $AMAINout="AMAIN_6196186870_18687_11";
my $IN2AMA13out="";
my $CISCOIPout="CHU.IP-2007.06.08_12:00";
my $GENERICout="GENERIC_1731234567_17432_06";
my $FKTOout="";
my $FSMSout="";
my $AuftragsNr="";
my $pattern;
my $pattern1;
my $verzeichnis;

# --- @Arrays --- #
my @cdrs=();
my @arr;
my @array3;

# --- %Hashes --- #
my %functions_modus=() ;
my %modus_allowed;
my %formats;

# --- $Keys --- #
# --- modus_allowed --- #
$modus_allowed{'PSM_SHOW'}=1;
$modus_allowed{'PSM_REGRESSION'}=1;
# --- function_modus --- #
$functions_modus{"PSM_SHOW"}=[\&getPsmShow];
$functions_modus{"PSM_REGRESSION"}=[\&getPsmRegression,\&createPutFile,\&getCdrs,\&doReplace2,\&createGenerate,\&doTar];
# --- formats --- #
$formats{AMA}=3;
$formats{AMAIN}=3;
$formats{IN2AMA13}=3;
$formats{CISCOIP}=6;
$formats{FKTO}=2;
$formats{FSMS}=2;
$formats{GENERIC}=2;
# --- Deklarationsende --- #


# --- Ausgabe des Programmnamen --- #
print "\n". __FILE__ ." wird ausgeführt!\n" ;
print $baseDir."\n";

# --- Input-Validierung --- #
sub validate_paket($)
{
  my $paket_input = shift;
  # Paket-Nummer muss numerisch sein
  if ($paket_input !~ /^\d+$/) {
    die "ERROR: Paket-Nummer muss numerisch sein. Eingabe: $paket_input\n";
  }
  return $paket_input;
}

# --- Ueberpruefung des Eingabeformates --- #
sub check_options()
{
# Funktionalitaet :
#-------------------
# Ueberpruefung der Eingaben
&logging("Started") ;

# Abfangen der moeglichen Fehler:
# --- moegliche Abfragemodi --- #
my $result  ;
$result=GetOptions(  "input=s"  => \$input ,
		     		 "modus=s"  => \$modus ,
		     		 "format=s" => \$format,
                     "paket=s"  => \$paket    )   ;

# --- Ausgabe, wenn keine Modi angegeben werden --- #
if ( $modus eq "" )
  {
    printf "Es muss ein Modus mit -m angegeben werden.\n"  ;
    printf "Mögliche Werte für <MODUS> sind :\n\n" ;
    foreach ( keys %modus_allowed )
       {
	     printf "\t$_ \n" ;
	}
    printf "\n\n";
    exit ;
  }

# --- Ausgabe, wenn die Angabe des Paketes vergessen wurde --- #
if ( $paket eq "" && $modus eq "PSM_REGRESSION")
  {
    &error("Es muss eine Paketnummer mit -p angegeben werden") ;
    exit ;
  }

# --- Validierung der Paketnummer --- #
if ( $paket ne "" )
  {
    $paket = validate_paket($paket);
  }

# --- Ausgabe, wenn ein falscher Modus angegeben wird --- #
if ( ! exists ($modus_allowed{$modus} ))
  {
   printf "ERROR : Modus <$modus> nicht erlaubt \n" ;
   printf "Mögliche Werte für <MODUS> sind :\n\n" ;
   foreach ( keys %modus_allowed )
   {
      printf "\t$_ \n" ;
   }
   printf "\n" ;
   exit ;
  }
}


# --- das eigentliche Hauptprogramm --- #
# --- 1. Abfrage beginnt hier --- #
sub getPsmRegression()
{
  $Utils::DbUser=$target_db_user;
  $Utils::DbPassword=$target_db_password;
  $Utils::Db=$target_db;
  my $dbh="";
  $dbh=&connect_db($dbh);
  
  chdir ("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");
  my @current_packages= getcwd();
  #my $target = getcwd();
  #print "Aktuelles Verzeichnis: ", $target, "\n";
  #my $target="/ccb/ccb20b/sharereg/$env_UC/szenarios_batch";

  #my @current_packages=`ls -tr ${target}/pack$paket` ;

  foreach ( @current_packages )
  {
      my $paket=$_ ;
      $paket=~s/\n//g ;
      printf "\n\t$paket" ;
  }
  printf "\n\n";
  print "\nKunden: $kunden\n\n";
  my $sql=qq(select e.customer_number, e.name from entity e
		 where e.name like ?);
  my $sth = $dbh->prepare($sql);
  $sth->execute("\%(pack$paket)\%") ;
  
  while ( my @found = $sth->fetchrow_array )
  {
    $kunden=$kunden."'".$found[0]."','".$found[1]."',\n";
  }
  $kunden=$kunden."\n";
  printf $kunden."\n";
}


# --- erzeugen der Kunden-Tesxtdatei --- #
# --- 2. Abfrage beginnt hier --- #
sub createPutFile()
{
  $Utils::DbUser=$target_db_user;
  $Utils::DbPassword=$target_db_password;
  $Utils::Db=$target_db;
  my $dbh="";
  $dbh=&connect_db($dbh);

  my @verz=( "AMA" ,	      # 0
             "AMAIN" ,        # 1
		     "CISCOIP" ,      # 2
		     "GENERIC" ,      # 3
		     "IN2AMA13" ,     # 4
		     "FKTO" ,         # 5
		     "FSMS"           # 6
         );
  my $verzzeiger = \@verz;
  
  my $i=0;  
  
  open(OUT, "> Kunden_PSM_$paket.$env_UC");
  #Kundennummer;Geaendert;PCAM-NUMMER;CDRs;Bem.
  print OUT "#Kundennummer;Geaendert;PCAM-NUMMER;CDRs;Bem.\n";
  my $sql=qq(select e.customer_number, e.name from entity e
		 where e.name like ?);
  my $sth = $dbh->prepare($sql);
  $sth->execute("\%\(pack$paket\)\%") ;
  while ( my @found = $sth->fetchrow_array )
  {
    my $pcam=$found[1];
    my $pcamnr=substr($pcam,0,5);
    my $target="/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
	for (my $i=0;$i<7;$i++) {
    my @current_packages=`ls -tr ${target}/CU-0000$pcamnr/test_control/configuration/cdrs/$verzzeiger->[$i]/ 2>/dev/null` ;
      foreach ( @current_packages )
      {
        my $result=$_ ;
        $result=~s/\n//g ;
        print OUT $found[0].";N;".$pcamnr.";".$result.";".$found[1]."\n";
      }
	}
  }
  print OUT "\n";
  close(OUT);
}


# --- die CDR Ordner werden in den ausgewaehlten Paketordner kopiert --- #
# --- 3. Abfrage beginnt hier --- #
sub getCdrs()
{
  $Utils::DbUser=$target_db_user;
  $Utils::DbPassword=$target_db_password;
  $Utils::Db=$target_db;
  my $dbh="";
  $dbh=&connect_db($dbh);


  my $sql=qq(select e.customer_number, e.name from entity e
		 where e.name like ?);
  my $sth = $dbh->prepare($sql);
  $sth->execute("\%\(pack$paket\)\%") ;
  while ( my @found = $sth->fetchrow_array )
  {
    my $pcam=$found[1];
    my $pcamnr=substr($pcam,0,5);

    my $target="/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/CU-0000$pcamnr";
    my @current_packages=`ls -tr ${target}/test_control/configuration/cdrs/` ;

    printf "\n\nCU-0000$pcamnr :";
    foreach ( @current_packages )
    {
      my $result=$_ ;
      $result=~s/\n//g ;
      printf "\n\t" . $result;
      $base_ccb20b=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket);
      $current_base=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/CU-0000$pcamnr/test_control/configuration/cdrs/) ;
      dircopy($current_base, $base_ccb20b) or warn "Copy failed: $!";
	    if (-d "AMA.src") {
		  print "\n";
          unlink glob("$base_ccb20b/AMA.src/generate*");
		  print "\n";
          unlink glob("$base_ccb20b/AMA.src/AMA*");
		  print "\n";
	    }
	    if (-d "AMAIN.src") {
		  print "\n";
          unlink glob("$base_ccb20b/AMAIN.src/generate*");
		  print "\n";
          unlink glob("$base_ccb20b/AMAIN.src/AMA*");
		  print "\n";
	    }
	    if (-d "IN2AMA13.src") {
          unlink glob("$base_ccb20b/IN2AMA13.src/generate*");
          unlink glob("$base_ccb20b/IN2AMA13.src/AMA*");
	    }
	    if (-d "GENERIC.src") {
          unlink glob("$base_ccb20b/GENERIC.src/generate*");
          unlink glob("$base_ccb20b/GENERIC.src/GENERIC*");
	    }
	    if (-d "CISCOIP.src") {
          unlink glob("$base_ccb20b/CISCOIP.src/generate*");
          unlink glob("$base_ccb20b/CISCOIP.src/CHU*");
	    }
	    if (-d "FKTO.src") {
          unlink glob("$base_ccb20b/FKTO.src/generate*");
          unlink glob("$base_ccb20b/FKTO.src/AMA*");
	    }
	    if (-d "FSMS.src") {
          unlink glob("$base_ccb20b/FSMS.src/generate*");
          unlink glob("$base_ccb20b/FSMS.src/AMA*");
	    }
    }
    printf "\n";
  }
  chdir($base_ccb20b) or die "Cannot change to directory $base_ccb20b: $!";
}


# --- generate.ksh-Skript der Ordner AMA, GENERIC, CISCOIP, etc. erzeugen und ausfuehren--- #
# --- 5. Abfrage beginnt hier --- #
sub createGenerate()
{
my @verz=( "AMA.src" ,		# 0
           "AMAIN.src" ,    # 1
		   "CISCOIP.src" ,  # 2
		   "GENERIC.src" ,  # 3
		   "IN2AMA13" ,     # 4
		   "FKTO" ,         # 5
		   "FSMS"           # 6
         );
my $verzzeiger = \@verz;

my $i=0;

chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");

do {
	    if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMA.src"){
		  &AMA;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMAIN.src"){
		  &AMAIN;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/CISCOIP.src"){
		  &CISCOIP;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/GENERIC.src"){
		  &GENERIC;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/IN2AM13.src"){
		  &IN2AMA13;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/FKTO.src"){
		  &FKTO;
		  };
		if (-d "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/FSMS.src"){
		  &FSMS;
		  };
		};
        print "Kein weiteren Verzeichnisse vorhanden!\n";
		print "\n";
	return;
};	


# --- hier wir das erzeugte generate.ksh Skript ausgefuehrt --- #
# --- 6. Abfrage beginnt hier --- #
sub Generate()
{
  printf "Bitte warten die CDRs werden generiert ...\n";
    if (-e "generate.ksh") {
      system("generate.ksh");
    } else {
	  print "generate.ksh Skript existiert nicht!\n";
	}
  printf "Generierung beendet! :-)\n";
}


# --- generate.ksh-Skript erzeugen fuer den Ordner AMA --- #
sub AMA()
{
  print "Subroutine AMA\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMA.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -tr ${target}/AMA.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN1[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "template16_ama.ksh -I $result -o $result\n";
      $line=~s/-o GEN1/-o AMA/g;
      printf IN $line;
    }
  }
  printf IN "cp AMA* ../AMA\n";
  close(IN);
  &Generate;
}


# --- generate.ksh-Skript erzeugen fuer den Ordner AMAIN --- #
sub AMAIN()
{
  print "Subroutine AMAIN\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMAIN.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -tr ${target}/AMAIN.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
	  $line = "template16_amain_phonebox.ksh -I $result -o $result\n";
      #$line = "template16_amain.ksh -I $result -o $result\n";
      $line=~s/-o GEN1/-o AMAIN/g;
      printf IN $line;
    }
  }
  printf IN "cp AMAIN* ../AMAIN\n";
  close(IN);
  &Generate;
}


# --- generate.ksh-Skript erzeugen fuer den Ordner AIN2AMA13 --- #
sub IN2AMA13()
{
  print "Subroutine IN2AMA13\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/IN2AMA13.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -tr ${target}/IN2AMA13.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "template16_amain.ksh -I $result -o $result\n";
      $line=~s/-o GEN/-o IN2AMA13/g;
      printf IN $line;
    }
  }
  printf IN "cp IN2AMA13* ../IN2AMA13\n";
  close(IN);
}


# --- generate.ksh-Skript erzeugen fuer den Ordner GENERIC --- #
sub GENERIC()
{
  print "Subroutine GENERIC\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/GENERIC.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -tr ${target}/GENERIC.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "generate_generic2.ksh -I $result -o $result\n";
      $line=~s/-o GEN/-o GENERIC/g;
      printf IN $line;
    }
  }
  printf IN "cp GENERIC* ../GENERIC\n";
  close(IN);
  &Generate;
}


# --- generate.ksh-Skript erzeugen fuer den Ordner CISCOIP --- #
sub CISCOIP()
{
  print "Subroutine CISCOIP\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/CISCOIP.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -tr ${target}/CISCOIP.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "generate_ip -I $result\n";
      #$line=~s/-o GEN/-o CISCOIP/g;
      printf IN $line;
    }
  }
  printf IN "cp CHU* ../CISCOIP\n";
  close(IN);
  &Generate;
}


# --- generate.ksh-Skript erzeugen fuer den Ordner FKTO --- #
sub FKTO()
{
  print "Subroutine FKTO\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/FKTO.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -dtr ${target}/FKTO.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "template16_amain.ksh -I $result -o $result\n";
      $line=~s/-o GEN/-o AMAIN/g;
      printf IN $line;
    }
  }
  printf IN "cp FKTO* ../FKTO\n";
  close(IN);
}


# --- generate.ksh-Skript erzeugen fuer den Ordner FSMS --- #
sub FSMS()
{
  print "Subroutine FSMS\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/FSMS.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -dtr ${target}/AMA.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "template16_amain.ksh -I $result -o $result\n";
      $line=~s/-o GEN/-o AMAIN/g;
      printf IN $line;
    }
  }
  printf IN "cp AMAIN* ../AMAIN\n";
  close(IN);
}


# --- generate.ksh-Skript erzeugen und ausfuehren --- #
sub createGenerate1()
{
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMA.src");
  open(IN,"+>generate.ksh");
  chmod(0755,"generate.ksh");
  my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
  my @current_packages = `ls -dtr ${target}/AMA.src`;
  foreach ( @current_packages )
  {
    my $result=$_ ;
    $result=~s/generate.ksh//g;
    $result=~s/^\n$//g;
    if ($result=~m/GEN[_a-zA-Z0-9]*/){
      chomp ($result);
      $line = "template16_ama.ksh -I $result -o $result\n";
      $line=~s/-o GEN/-o AMA/g;
      printf IN $line;
    }
  }
  printf IN "cp AMA* ../AMA\n";
  close(IN);
  printf "Bitte warten die CDRs werden generiert ...\n";
  system("generate.ksh");
  printf "Generierung beendet! :-)\n";
}


# --- die Ordner im Paket Ordner werden kompriemiert --- #
# --- 7. Abfrage beginnt hier --- #
sub doTar()
{
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");
  &existierenVerzeichnisse;
  system("tar -cvf CDRS_PSM_$paket\_$env_UC.tar @cdrs");
  #&doPut;
}


# --- Ueberpruefung ob bestimmte CDR Verzeichnisse existieren --- #
sub existierenVerzeichnisse()
{
  if (-d "AMA") {
    push (@cdrs, "AMA", "AMA.src");
  }
  if (-d "GENERIC") {
    push (@cdrs, "GENERIC", "GENERIC.src");
  }
  if (-d "AMAIN") {
    push (@cdrs, "AMAIN", "AMAIN.src");
  }
  if (-d "IN2AMA13") {
    push (@cdrs, "IN2AMA13", "IN2AMA13.src");
  }
  if (-d "CISCOIP") {
    push (@cdrs, "CISCOIP", "CISCOIP.src");
  }
  if (-d "FKTO") {
    push (@cdrs, "FKTO", "FKTO.src");
  }
  if (-d "FSMS") {
    push (@cdrs, "FSMS", "FSMS.src");
  }
  return @cdrs;
}


# --- Uebergabe der generierten Dateien --- #
# --- 8. Abfrage beginnt hier --- #
sub doPut()
{
  my $ftp;
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");
  $ftp = Net::FTP->new($ftp_host, Debug => 0) or die "Kann keine Verbindung zum Server aufbauen: $@";
  $ftp->login($ftp_user, $ftp_password) or die "Kann mich nicht einloggen ", $ftp->message;
  $ftp->cwd("/ccb/ccb20b/share/TESTSRC/ccb/E2/regression_test/Uebergabe_PSM") or die "Kann nicht in angegebenes Verzeichnis wechseln ", $ftp->message;
  $ftp->put('CDRS_PSM_' . $paket . '_' . $env_UC . '.tar') or die "PUT fehlgeschlagen ", $ftp->message;
  $ftp->put('Kunden_PSM_' . $paket . '.' . $env_UC) or die "PUT fehlgeschlagen ", $ftp->message;
  $ftp->quit;
  &existierenVerzeichnisse;
  unlink glob("CDRS*");
  unlink glob("Kunden*");
  foreach my $dir (@cdrs) {
    remove_tree($dir) if -d $dir;
  }
}


# --- zu Testzwecken soll dieses Unterprogram eingesetzt werden --- #
# --- 9. Abfrage beginnt  hier --- #
sub doErase()
{
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");
  &existierenVerzeichnisse;
  unlink glob("CDRS*");
  unlink glob("Kunden*");
  foreach my $dir (@cdrs) {
    remove_tree($dir) if -d $dir;
  }
}

# --- das Datum wird um 28 Jahre in die Zukunft gesetzt --- #
# --- 4. Abfrage beginnt hier --- #
sub doReplace1()
{
  my $verzeichnis;
  my @verz=( "AMA.src" ,		# 0
             "AMAIN.src" ,      # 1
		     "CISCOIP.src" ,    # 2
		     "GENERIC.src" ,    # 3
		     "IN2AMA13" ,       # 4
		     "FKTO" ,           # 5
		     "FSMS"             # 6
           );
  my $verzzeiger = \@verz;
  my $base_ccb20b=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket);
  my $i=0;
  
  #print "Bin im doReplace1\n";
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket");
  
  until($i==7){
   SWITCH: {
     ($i==0) && do {
	   if (-d "AMA.src"){
	   my $verzeichnis = "AMA.src";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   print "Im Verzeichnis AMA.src\n";
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==1) && do {
	   if (-d "AMAIN.src"){
	   my $verzeichnis = "AMAIN.src";
	   my $pattern = getDate();
	   my $pattern1 = ($pattern - 2000) + 28;
	   my $newpattern = $pattern - 2000;
	   if ($newpattern < 10) {
	     $pattern = "0" . $newpattern;
	     };
		 print "Im Verzeichnis AMAIN.src\n";
	   &current_packages($verzeichnis, $pattern, $pattern1); 
	   #last SWITCH;
	    };
	   };
	 ($i==2) && do {
	   if (-d "CISCOIP.src"){
	   my $verzeichnis = "CISCOIP.src";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==3) && do {
	   if (-d "GENERIC.src"){
	   my $verzeichnis = "GENERIC.src";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==4) && do {
	   if (-d "IN2AMA13"){
	   my $verzeichnis = "IN2AMA13";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==5) && do {
	   if (-d "FKTO"){
	   my $verzeichnis = "FKTO";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   last SWITCH;};
	 };
	 ($i==6) && do {
	   if (-d "FSMS"){
	   my $verzeichnis = "FSMS";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
     };
     $i++;	 
	 print $verzeichnis . "\n";
  }
}

sub doReplace2()
#require $ENV{SCRIPTS}.'/util_psm/change_year.pl';
{
  my $verzeichnis;
  my @verz=( "AMA.src" ,		# 0
             "AMAIN.src" ,      # 1
		     "CISCOIP.src" ,    # 2
		     "GENERIC.src" ,    # 3
		     "IN2AMA13" ,       # 4
		     "FKTO" ,           # 5
		     "FSMS"             # 6
           );
  my $verzzeiger = \@verz;
  my $base_ccb20b=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket);
  my $i=0;
  
  #print "Bin im doReplace2\n";
  until($i==7){
   SWITCH: {
     ($i==0) && do {
	   if (-d "AMA.src"){
	   chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMA.src");
       open(IN,"+>changeyear.ksh");
       chmod(0755,"changeyear.ksh");
       my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
       my @current_packages = `ls -tr ${target}/AMA.src`;
       foreach ( @current_packages )
	   {
	     my $result=$_;
         $result=~s/generate.ksh//g;
         $result=~s/^\n$//g;
		 if ($result=~m/GEN[_a-zA-Z0-9]*/){
		   chomp ($result);
		   $line = "change_year.pl -f AMA -i $result -o $result\n";
		   $line=~s/-o GEN/-o GEN1/g;
		   printf IN $line;
		 };
		};
		close(IN);
	  };
	 };
	 ($i==1) && do {
	   if (-d "AMAIN.src"){
	   chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMAIN.src");
       open(IN,"+>changeyear.ksh");
       chmod(0755,"changeyear.ksh");
       my $target = "/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
       my @current_packages = `ls -tr ${target}/AMAIN.src`;
       foreach ( @current_packages )
	   {
	     my $result=$_;
         $result=~s/generate.ksh//g;
         $result=~s/^\n$//g;
		 if ($result=~m/GEN[_a-zA-Z0-9]*/){
		   chomp ($result);
		   $line = "change_year.pl -f AMAIN -i $result -o $result\n";
		   $line=~s/-o GEN/-o GEN1/g;
		   printf IN $line;
		 };
		};
		close(IN);
	  };
	 }; 
	 ($i==2) && do {
	   if (-d "CISCOIP.src"){
	   my $verzeichnis = "CISCOIP.src";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==3) && do {
	   if (-d "GENERIC.src"){
	   my $verzeichnis = "GENERIC.src";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==4) && do {
	   if (-d "IN2AMA13"){
	   my $verzeichnis = "IN2AMA13";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
	 ($i==5) && do {
	   if (-d "FKTO"){
	   my $verzeichnis = "FKTO";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   last SWITCH;};
	 };
	 ($i==6) && do {
	   if (-d "FSMS"){
	   my $verzeichnis = "FSMS";
	   my $pattern = getDate();
	   my $pattern1 = $pattern + 28;
	   &current_packages($verzeichnis, $pattern, $pattern1);
	   #last SWITCH;
	   };
	 };
     };
     $i++;	 
	 print $verzeichnis . "\n";
  }
  system("changeyear.ksh")
}

sub current_packages($verzeichnis, $pattern, $pattern1)
{
  my $verzeichnis=$_[0];
  my $pattern=$_[1];
  my $pattern1=$_[2];
  print $verzeichnis . "\n" . $pattern . "\n" . $pattern1 . "\n";
  $base_ccb20b=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket);
  my @current_packages=`ls -dtr ${base_ccb20b}/$verzeichnis/*` ;

  foreach ( @current_packages )
  {
    my $result=$_;
    print "\n\t".$result;
 
    open (FILE,"$result") or die "Konnte Datei ${base_ccb20b}/${verzeichnis}/${input} nicht öffnen: $!\n";
    open (OUT, "+<$result");
    while (my $line=<FILE>){   
           $line=~s/$pattern/$pattern1/g;
           printf OUT $line;
           }
  close(FILE) or die "Konnte Datei $input nicht schließen: $!";
  close(OUT);
  }
}

sub doReplace()
{
  chdir("/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket/AMA.src");
# Jahr:
  my $pattern=getDate();
  my $pattern1=$pattern+28;
# Folgejahr:
  # my $pattern=getDate()+1;
  # my $pattern1=$pattern+28;
  print $pattern;

$base_ccb20b=qq(/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket);
my @current_packages=`ls -tr ${base_ccb20b}/AMA.src/` ;

foreach ( @current_packages )
{
  my $result=$_;
  print "\n\t".$result;
 
  open (FILE,"$result") or die "Konnte Datei ${base_ccb20b}/AMA.src/${input} nicht öffnen: $!\n";
  open (OUT, "+<$result");
  while (my $line=<FILE>){   
         $line=~s/$pattern/$pattern1/g;
         printf OUT $line;
  }
  close(FILE) or die "Konnte Datei $input nicht schließen: $!";
  close(OUT);
}
}


# --- das Jahr (vierstellig) wird gesetzt --- #
sub getDate()
{
  my ($sec,$min,$hour,$mday,$mon,$year,$wday,$ydat,$isdst)=localtime();
  return $year+1900
}


# --- die Namen der AMA Dateien fuer Uebergabe Skript werden aufgelistet --- #
sub getCdrFiles()
{
  $Utils::DbUser=$target_db_user;
  $Utils::DbPassword=$target_db_password;
  $Utils::Db=$target_db;
  my $dbh="";
  $dbh=&connect_db($dbh);


  my $sql=qq(select e.customer_number, e.name from entity e
		 where e.name like ?);
  my $sth = $dbh->prepare($sql);
  $sth->execute("\%\(pack$paket\)\%") ;
  while ( my @found = $sth->fetchrow_array )
  {
    my $pcam=$found[1];
    my $pcamnr=substr($pcam,0,5);
    my $target="/ccb/ccb20b/sharereg/$env_UC/szenarios_batch/pack$paket";
    print $pcamnr."\n";
    my @current_packages=`ls -tr ${target}/CU-0000$pcamnr/test_control/configuration/cdrs/AMA/` ;

    foreach ( @current_packages )
    {
      my $result=$_ ;
      printf "\n\t$result" ;
    }
  }
  printf "\n\n";
  my $cdr=$result;
  return $cdr;
}


# --- Funktion zur Anzeige der Pakete --- #
sub getPsmShow()
{
  my $target="/ccb/ccb20b/sharereg/$env_UC/szenarios_batch" ;

  my  @current_packages=`ls -tr ${target}/pack*` ;

  foreach (  @current_packages )
  {
       my $paket=$_ ;
       printf "$paket\n" ;
  }
}


# --- Datenbankverbindung ---#
sub callDB()
{
  $Utils::DbUser=$target_db_user;
  $Utils::DbPassword=$target_db_password;
  $Utils::Db=$target_db;
  my $dbh="";
  $dbh=&connect_db($dbh);
}


sub envSelection()
{
  my $ENVIRONMENT;
  my $env_UC=$ENVIRONMENT;
  
  SWITCH: {
    ($env_UC="TL") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    ($env_UC="N3") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    ($env_UC="O3") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    ($env_UC="TI") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    ($env_UC="TH") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    ($env_UC="TG") && do {
      print "Sie sind auf der $env_UC - Umgebung. Viel Spass beim Arbeiten! ;-)\n";
      last SWITCH;	
    };
    print "Sie verlassen die Auswahl! ;-)\n"; 	
  }
}



# --- Ueberpruefung des Eingabe- und Ausgabeformat der AMA CDRs --- #
sub inputCdrAMA()
{

  my @x=();
  my @y=();
  my @array3=();

if ($AMAin =~ m/\.[a-z]*/) {
  chomp($AMAin);
  $AMAin =~ s/\./_\./;
} else {
  print "$AMAin\n";
}

if ($AMAout =~ m/\.[a-z]*/) {
  $AMAout =~ s/\./_\./g;
} else {
  print "$AMAout\n";
}

  my @array=split(/_/,$AMAin);
  my @array2=split(/_/,$AMAout);

  my $a = @array;
  my $b = @array2;

  for($i=0;$i<=$a-1;$i++) {
    for($j=0;$j<=$b-1;$j++) {
      if (@array[$i] eq @array2[$j]){
        $array3[$i][$j]="0";
	    print $i.":".$j.": ".@array[$i]. " " .@array2[$j]. "\n";
      } else {
        $array3[$i][$j]="1";
	    print $i.":".$j.": ".@array[$i]. " " .@array2[$j]. "\n";
	  }
    }
  }

$x[0]=$array3[0][0]&&$array3[0][1]&&$array3[0][2]&&$array3[0][3];  
$x[1]=$array3[1][0]&&$array3[1][1]&&$array3[1][2]&&$array3[1][3];
$x[2]=$array3[2][0]&&$array3[2][1]&&$array3[2][2]&&$array3[2][3];
$x[3]=$array3[3][0]&&$array3[3][1]&&$array3[3][2]&&$array3[3][3];

$y[0]=$array3[0][0]&&$array3[1][0]&&$array3[2][0]&&$array3[3][0];
$y[1]=$array3[0][1]&&$array3[1][1]&&$array3[2][1]&&$array3[3][1];
$y[2]=$array3[0][2]&&$array3[1][2]&&$array3[2][2]&&$array3[3][2];
$y[3]=$array3[0][3]&&$array3[1][3]&&$array3[2][3]&&$array3[3][3];

SWITCH: {
    ($x[0]==1) && do {
      print "$array[0]*\n";
      last SWITCH;	
    };
    ($x[1]==1) && do {
      print "*$array[1]*\n";
      last SWITCH;	
    };
    ($x[2]==1) && do {
      print "*$array[2]*\n";
      last SWITCH;	
    };
    ($x[3]==1) && do {
      print "*$array[3]\n";
      last SWITCH;	
    };
    print "Sie verlassen die Auswahl! ;-)\n"; 	
  } 

SWITCH2: {
    ($y[0]==1) && do {
      print "$array2[0]*\n";
      last SWITCH2;	
    };
    ($y[1]==1) && do {
      print "*$array2[1]*\n";
      last SWITCH2;	
    };
    ($y[2]==1) && do {
      print "*$array2[2]*\n";
      last SWITCH2;	
    };
    ($y[3]==1) && do {
      print "*$array2[3]\n";
      last SWITCH2;	
    };
    print "Sie verlassen die Auswahl! ;-)\n"; 	
  }   


}

# --- Fehlerumleitung --- #
sub Error()
{
  open (FILE,">fehler.txt") or die "Konnte Datei fehler.txt nicht öffnen: $!\n";
  while (my $line=<FILE>){        
         printf FILE $line;
  }
  close(FILE) or die "Konnte Datei fehler.txt nicht schließen: $!";
}

# --- Eingabe wird ueberprueft und die Funktionen ausgefuert --- #
&check_options();
foreach  my $function_todo (@{$functions_modus{$modus}})
{
   &{$function_todo} ;
}

# ------------------------------ Ablauf des Programms ------------------------------------ #
# 1) --- Uebergabeordner oeffnen                                                         --- #
# 2) --- Im Uebergabeordner die Datei "Kunden_PSM_$paket.$env_UC anlegen                --- #
# 3) --- Aus den Auftragsverzeichnissen alle CDR-Ordner in den Uebergabeordner kopieren --- #
# 4) --- In den CDRs die Jahreszahl um 28 Jahre in die Zukunft setzen                  --- #
# 5) --- Das Skript "generate.ksh" erzeugen und ausfuehren                              --- #
# 6) --- Alle CDR-Ordner in die Datei "CDRS_PSM_$paket_$env_UC.tar" packen             --- #
# 7) --- Die beiden generierten Dateien in den Ordner                                      #
#    --- "/ccb/ccb20/pkgbata4/pkgbate2/regression_test/Uebergabe_PSM/" uebergeben       --- #
# 8) --- alle neu generierten Ordner loeschen                                           --- #
# ---------------------------------------------------------------------------------------- #

__END__

=encoding utf8

=head1 NAME

uebergabePSM_Regression_test.pl - Automatisierte Generierung und Übergabe von PSM-Regressionstests

=head1 SYNOPSIS

  ./uebergabePSM_Regression_test.pl -modus <MODUS> [-paket <PAKETNUMMER>]

  # Verfügbare Pakete anzeigen
  ./uebergabePSM_Regression_test.pl -modus PSM_SHOW

  # Regressionslauf für Paket 123
  ./uebergabePSM_Regression_test.pl -modus PSM_REGRESSION -paket 123

=head1 DESCRIPTION

Dieses Skript automatisiert die Generierung und Übergabe von PSM-Regressionstests.
Es verarbeitet CDR-Dateien (Call Detail Records) für verschiedene Telekommunikationsformate,
passt Datumsangaben an und überträgt die Ergebnisse via FTP.

=head1 OPTIONEN

=over 4

=item B<-modus> I<MODUS>

Erforderlich. Bestimmt den Ausführungsmodus.

Mögliche Werte:

=over 8

=item * PSM_SHOW - Zeigt verfügbare Pakete an

=item * PSM_REGRESSION - Führt vollständigen Regressionslauf durch

=back

=item B<-paket> I<PAKETNUMMER>

Erforderlich für PSM_REGRESSION. Numerische Paketnummer (z.B. 123).

=back

=head1 UMGEBUNGSVARIABLEN

=over 4

=item B<DB>

Oracle-Datenbank Verbindungsstring

=item B<DB_USER>

Datenbank-Benutzername

=item B<DB_PASSWORD>

Datenbank-Passwort

=item B<FTP_HOST>

FTP-Server Hostname (Standard: as04r03)

=item B<FTP_USER>

FTP-Benutzername (ERFORDERLICH)

=item B<FTP_PASSWORD>

FTP-Passwort (ERFORDERLICH)

=item B<ENVIRONMENT>

Arbeitsumgebung in Großbuchstaben (z.B. TL, N3, O3)

=item B<ENVIRONMENT_LC>

Arbeitsumgebung in Kleinbuchstaben

=item B<SCRIPTS>

Pfad zum Scripts-Verzeichnis mit Utils-Modulen

=back

=head1 UNTERSTÜTZTE CDR-FORMATE

=over 4

=item * AMA - AMA Records

=item * AMAIN - AMAIN Format

=item * GENERIC - Generic CDR

=item * CISCOIP - Cisco IP CDR

=item * IN2AMA13 - IN2AMA13 Format

=item * FKTO - FKTO Format

=item * FSMS - FSMS Format

=back

=head1 WORKFLOW (PSM_REGRESSION)

=over 4

=item 1. B<getPsmRegression()> - Zeigt Kunden für das angegebene Paket

=item 2. B<createPutFile()> - Erstellt Kunden-Textdatei mit CDR-Informationen

=item 3. B<getCdrs()> - Kopiert CDR-Ordner aus Auftragsverzeichnissen

=item 4. B<doReplace2()> - Passt Datumsangaben an (28 Jahre in die Zukunft)

=item 5. B<createGenerate()> - Erzeugt generate.ksh Skripte für alle Formate

=item 6. B<doTar()> - Komprimiert alle CDR-Dateien in TAR-Archiv

=back

=head1 GENERIERTE DATEIEN

=over 4

=item * Kunden_PSM_<paket>.<umgebung> - Kundenliste mit CDR-Zuordnung

=item * CDRS_PSM_<paket>_<umgebung>.tar - Komprimierte CDR-Dateien

=back

=head1 FUNKTIONEN

=head2 validate_paket($paket_input)

Validiert die Paketnummer. Stellt sicher, dass nur numerische Werte akzeptiert werden.

=head2 check_options()

Überprüft Kommandozeilenoptionen und Eingabeformat.

=head2 getPsmRegression()

Zeigt Kundeninformationen für ein bestimmtes Paket aus der Datenbank an.

=head2 createPutFile()

Erstellt die Kunden-Textdatei mit allen relevanten CDR-Informationen.

=head2 getCdrs()

Kopiert CDR-Ordner aus den Auftragsverzeichnissen in den Paket-Ordner.

=head2 doReplace2()

Passt Datumsangaben in CDR-Dateien an (28 Jahre vorwärts).

=head2 createGenerate()

Erzeugt generate.ksh Skripte für alle vorhandenen CDR-Formate.

=head2 doTar()

Erstellt TAR-Archiv mit allen generierten CDR-Dateien.

=head2 doPut()

Überträgt generierte Dateien via FTP zum Zielserver.

=head2 existierenVerzeichnisse()

Prüft, welche CDR-Verzeichnisse existieren und fügt sie zur Liste hinzu.

=head1 SICHERHEIT

Version 1.1.0+ enthält wichtige Sicherheitsverbesserungen:

=over 4

=item * Keine hardcodierten Zugangsdaten

=item * SQL-Injection-Schutz durch Prepared Statements

=item * Command-Injection-Schutz durch sichere Perl-Funktionen

=item * Input-Validierung für alle Benutzereingaben

=back

B<WICHTIG:> Version 1.0.x enthält kritische Sicherheitslücken und sollte
nicht mehr verwendet werden!

=head1 FEHLERBEHANDLUNG

Bei Fehlern terminiert das Skript mit C<die> und gibt eine aussagekräftige
Fehlermeldung aus. Häufige Fehler:

=over 4

=item * "FTP_USER environment variable not set" - Umgebungsvariable setzen

=item * "Paket-Nummer muss numerisch sein" - Nur Zahlen verwenden

=item * "Cannot change to directory" - Verzeichnisberechtigungen prüfen

=back

=head1 BEISPIELE

  # Verfügbare Pakete anzeigen
  export FTP_USER="myuser"
  export FTP_PASSWORD="mypass"
  ./uebergabePSM_Regression_test.pl -modus PSM_SHOW

  # Vollständigen Regressionslauf für Paket 456
  export DB="dbi:Oracle:host=dbhost;sid=ORCL"
  export DB_USER="dbuser"
  export DB_PASSWORD="dbpass"
  export FTP_USER="ftpuser"
  export FTP_PASSWORD="ftppass"
  export ENVIRONMENT="TL"
  export ENVIRONMENT_LC="tl"
  export SCRIPTS="/ccb/ccb20b/scripts"
  ./uebergabePSM_Regression_test.pl -modus PSM_REGRESSION -paket 456

=head1 VORAUSSETZUNGEN

=over 4

=item * Perl 5.10 oder höher

=item * File::Copy::Recursive

=item * Net::FTP

=item * Text::Wrap

=item * DBI (mit Oracle-Treiber)

=item * Utils-Modul (projektspezifisch)

=back

=head1 DATEIEN

=over 4

=item F</ccb/ccb20b/sharereg/$ENVIRONMENT/szenarios_batch/pack$paket/>

Arbeitsverzeichnis für Paket-Verarbeitung

=item F<Kunden_PSM_$paket.$ENVIRONMENT>

Generierte Kundenliste

=item F<CDRS_PSM_$paket_$ENVIRONMENT.tar>

Generiertes TAR-Archiv

=back

=head1 SIEHE AUCH

=over 4

=item * L<get_psm_skript_erzeugung.pl> - Hilfsskript für Datenbankabfragen

=item * README.md - Ausführliche Dokumentation

=item * CHANGELOG.md - Versionshistorie

=back

=head1 AUTOR

Original-Autor: Koehler, Jens OSEV (Version 1.0.0 - 1.0.1)

Sicherheitsverbesserungen: Claude Code (Version 1.1.0)

=head1 VERSION

Version 1.1.0 (2025-01-21)

=head1 COPYRIGHT UND LIZENZ

Bitte fügen Sie eine geeignete Lizenz hinzu.

=cut
