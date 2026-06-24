with source as (

    select * from {{ source('raw', 'zendesk_tickets_raw') }}

),

cleaned as (

    select
        ticket_id,
        nullif(trim(requester_external_id), '')             as player_id,
        requester_email_domain,

        created_at,
        updated_at,
        closed_at,

        lower(status)                                       as status,
        lower(priority)                                     as priority,
        lower(ticket_type)                                  as ticket_type,
        lower(channel)                                      as channel,

        subject,
        description_preview,
        nullif(trim(tags), '')                              as tags,
        group_name,
        assignee_name,
        lower(satisfaction_rating)                          as satisfaction_rating,

        first_reply_time_minutes,
        full_resolution_time_minutes

    from source
    where ticket_id is not null

)

select * from cleaned
