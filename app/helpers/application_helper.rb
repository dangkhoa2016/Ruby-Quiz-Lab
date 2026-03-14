module ApplicationHelper
  include Pagy::Frontend

  def pagy_nav(pagy, id: nil, aria_label: nil, **vars)
    id = %( id="#{id}") if id
    a  = pagy_anchor(pagy)

    html = %(<nav#{id} class="pagy nav" aria-label="Pagination">)

    # First page link
    first_icon = '<svg class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" d="m18.75 4.5-7.5 7.5 7.5 7.5m-6-15L5.25 12l7.5 7.5" /></svg>'
    html << if pagy.page > 1
              a.(1, first_icon, aria_label: 'First page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{first_icon}</a>)
            end

    # Previous link
    prev_icon = '<svg class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" d="M15.75 19.5 8.25 12l7.5-7.5" /></svg>'
    html << if (p_prev = pagy.prev)
              a.(p_prev, prev_icon, aria_label: 'Previous page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{prev_icon}</a>)
            end

    # Pages
    pagy.series(**vars).each do |item|
      html << case item
              when Integer then a.(item)
              when String  then %(<a role="link" aria-disabled="true" aria-current="page" class="current">#{pagy.label_for(item)}</a>)
              when :gap    then %(<span class="gap">...</span>)
              else raise Pagy::InternalError, "expected item types: Integer, String or :gap; got #{item.inspect}"
              end
    end

    # Next link
    next_icon = '<svg class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" d="m8.25 4.5 7.5 7.5-7.5 7.5" /></svg>'
    html << if (p_next = pagy.next)
              a.(p_next, next_icon, aria_label: 'Next page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{next_icon}</a>)
            end

    # Last page link
    last_icon = '<svg class="w-5 h-5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="2" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" d="m5.25 4.5 7.5 7.5-7.5 7.5m6-15 7.5 7.5-7.5 7.5" /></svg>'
    html << if pagy.page < pagy.last
              a.(pagy.last, last_icon, aria_label: 'Last page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{last_icon}</a>)
            end

    html << %(</nav>)
  end
end
