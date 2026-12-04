process judge_sample_size {
   input:
   path fam

   output:
   stdout

   script:
   """
   if [[ \$(awk '{count++} END {print count}' "$fam") -gt 100 ]]; then
       echo "true,\$(awk '{count++} END {print count}' "$fam")"
   else
       echo "false,\$(awk '{count++} END {print count}' "$fam")"
   fi
   """
}
