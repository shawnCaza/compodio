
interface epDate{
    dtStr:string
}

function EpDate({dtStr}:epDate) {
    const calendarDate = /^\d{4}-\d{2}-\d{2}$/.test(dtStr);
    const published = dtStr.endsWith('Z');
    const date = new Date(calendarDate || published ? dtStr : dtStr.replace(/-/g, '/'));
    const options: Intl.DateTimeFormatOptions = {
        weekday: 'long', year: 'numeric', month: 'short', day: 'numeric',
        timeZone: calendarDate ? 'UTC' : published ? 'America/Toronto' : undefined,
    };

    return (
        <>
            {date.toLocaleDateString('en-US', options)}
        </>
    )
} 

export default EpDate;
