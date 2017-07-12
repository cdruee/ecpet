#!/usr/bin/awk
BEGIN{
print "!----------------------------------------------------------------------"
print "module ec_default"
print "!----------------------------------------------------------------------"
print "!  code template to include default configuration file"
print "!  as character variable at compile time"
print "!"
print "CHARACTER (LEN=1), PARAMETER:: newline=CHAR(10)"
print "CHARACTER (LEN=*), PARAMETER:: defaultconf = &"
}
{
  gsub("#.*","")
  if (length($0)>0){
    indent=""
    while (length($0) > 72) {
      frag=substr($0,1,72)
      $0=substr($0,73)
      print indent"  '"frag"' // &"
      indent="  "
    }
    print indent"  '"$0"'//newline// &"
  }
}
END{
print "  ''"
print "!----------------------------------------------------------------------"
print "end module ec_default"
}
