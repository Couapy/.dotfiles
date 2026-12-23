function monitor
    argparse s/stack= 'i/interval=' h/help -- $argv

    if set -q _flag_help
        _monitor_help
        return 0
    end

    if not set -q _flag_stack
        echo "Error: --stack is required"
        _monitor_help
        return 1
    end

    if not set -q _flag_interval
        echo "Error: --interval is required"
        _monitor_help
        return 1
    end

    set cmd "docker stack ps $_flag_stack --format 'table {{.Name}}\t{{.Node}}\t{{.CurrentState}}\t{{.Error}}' | GREP_COLORS='mt=7' grep --color=always -e '.*Running.*' -e '^'"
    while true
        set result (eval $cmd)
        clear
        for line in (string split \n $result)
          echo -e "$line"
        end
        echo -e "\nLast updated: $(date +'%Y-%m-%d %H:%M:%S') (every $_flag_interval seconds)"
        sleep $_flag_interval
    end
end

function _monitor_help
    echo "Usage: monitor -s <stack> -i <interval>"
    echo ""
    echo "Options:"
    echo "  -s, --stack <stack>       The name of the stack to monitor"
    echo "  -i, --interval <interval> The interval in seconds to refresh the monitor"
end
