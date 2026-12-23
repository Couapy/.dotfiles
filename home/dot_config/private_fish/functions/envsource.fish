function envsource
  for line in (cat $argv | grep -v '^#' | grep -v '^\s*$')
    set -l item (string split -m 1 '=' $line)
    if string match -qr '^\s*".*"$' $item[2]
      # Handle double-quoted values
      set -gx $item[1] (string replace -ra '^\s*"|"\s*$' '' $item[2])
    else
      # Handle non-quoted values
      set -gx $item[1] $item[2]
    end
    echo "Exported key $item[1] = $item[2]"
  end
end
