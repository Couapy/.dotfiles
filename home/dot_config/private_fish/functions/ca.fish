function ca --description 'Claude agent view with every repo under ~/Documents reachable via @'
    # Agent view only offers @<repo> for git repos one level below its launch
    # directory, and ours live three levels deep: expose them all in one hub.
    # Dispatched sessions run in the link's real path, so history and memory
    # stay shared with sessions started from the repo itself.
    set -l hub ~/code
    mkdir -p $hub
    # Rebuilt on each launch so new and removed repos are picked up.
    find $hub -maxdepth 1 -type l -delete

    for repo in (path dirname ~/Documents/*/*/*/.git)
        set -l name (path basename $repo)
        if test -L $hub/$name
            set name (path basename (path dirname $repo))-$name
        end
        ln -s $repo $hub/$name
    end

    pushd $hub
    claude agents $argv
    popd
end
