function morning
     ssh -t -i $HOME/.ssh/jrmy911 jrmy911@arch-pi.netbird.cloud "PATH=\$HOME/.local/bin:\$PATH morning $argv"
 
end
