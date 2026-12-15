#include "boardmodel.h"

#include <QRandomGenerator>
#include <QQueue>
#include <algorithm>

BoardModel::BoardModel(QObject *parent)
    : QAbstractListModel(parent)
{
    m_cells.resize(m_rows * m_columns);
}

// ---------------------------------------------------------------------------
// QAbstractListModel
// ---------------------------------------------------------------------------

int BoardModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_cells.size());
}

QVariant BoardModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || !isValid(index.row()))
        return {};

    const Cell &cell = m_cells.at(index.row());
    switch (role) {
    case IsOpenRole:        return cell.isOpen;
    case HasMineRole:       return cell.hasMine;
    case HasFlagRole:       return cell.hasFlag;
    case AdjacentMinesRole: return int(cell.adjacentMines);
    case IsExplodedRole:    return cell.exploded;
    default:                return {};
    }
}

QHash<int, QByteArray> BoardModel::roleNames() const
{
    return {
        { IsOpenRole,        "isOpen" },
        { HasMineRole,       "hasMine" },
        { HasFlagRole,       "hasFlag" },
        { AdjacentMinesRole, "adjacentMines" },
        { IsExplodedRole,    "isExploded" },
    };
}

// ---------------------------------------------------------------------------
// Public actions
// ---------------------------------------------------------------------------

void BoardModel::revealCell(int index)
{
    if (!isValid(index) || m_state != Playing)
        return;

    const Cell &cell = m_cells.at(index);
    if (cell.isOpen || cell.hasFlag)
        return;

    setLastRevealIndex(index);

    // Safe first move: mines are placed only now.
    if (!m_started) {
        placeMines(index);
        setStarted(true);
    }

    if (m_cells.at(index).hasMine) {
        explode(index);
        return;
    }

    int minChanged = index, maxChanged = index;
    openArea(index, minChanged, maxChanged);
    notifyRange(minChanged, maxChanged, { IsOpenRole });
    checkWin();
}

void BoardModel::toggleFlag(int index)
{
    if (!isValid(index) || m_state != Playing)
        return;

    Cell &cell = m_cells[index];
    if (cell.isOpen)
        return;

    cell.hasFlag = !cell.hasFlag;
    setFlagsPlaced(m_flagsPlaced + (cell.hasFlag ? 1 : -1));
    notifyRange(index, index, { HasFlagRole });
}

void BoardModel::chordCell(int index)
{
    if (!isValid(index) || m_state != Playing)
        return;

    const Cell &cell = m_cells.at(index);
    if (!cell.isOpen || cell.adjacentMines == 0)
        return;

    const QVector<int> around = neighbours(index);
    const int flagsAround = int(std::count_if(around.cbegin(), around.cend(),
                                              [this](int i) { return m_cells.at(i).hasFlag; }));
    if (flagsAround != cell.adjacentMines)
        return;

    setLastRevealIndex(index);

    // A flag is misplaced - the player hits the first unflagged mine.
    for (int n : around) {
        const Cell &c = m_cells.at(n);
        if (!c.isOpen && !c.hasFlag && c.hasMine) {
            explode(n);
            return;
        }
    }

    int minChanged = index, maxChanged = index;
    for (int n : around) {
        const Cell &c = m_cells.at(n);
        if (!c.isOpen && !c.hasFlag)
            openArea(n, minChanged, maxChanged);
    }
    notifyRange(minChanged, maxChanged, { IsOpenRole });
    checkWin();
}

void BoardModel::resetGame()
{
    beginResetModel();
    m_cells.fill(Cell{}, m_rows * m_columns);
    m_openedCount = 0;
    endResetModel();

    setFlagsPlaced(0);
    setStarted(false);
    setLastRevealIndex(-1);
    setGameState(Playing);
}

void BoardModel::newGame(int rows, int columns, int mines)
{
    rows = std::clamp(rows, 2, 99);
    columns = std::clamp(columns, 2, 99);
    // At least one cell must stay mine-free (for the first click).
    mines = std::clamp(mines, 1, rows * columns - 1);

    const bool changed = rows != m_rows || columns != m_columns || mines != m_mineCount;
    m_rows = rows;
    m_columns = columns;
    m_mineCount = mines;

    resetGame();
    if (changed) {
        emit dimensionsChanged();
        emit flagsRemainingChanged();
    }
}

// ---------------------------------------------------------------------------
// Internal logic
// ---------------------------------------------------------------------------

QVector<int> BoardModel::neighbours(int index) const
{
    QVector<int> result;
    result.reserve(8);
    const int x = index % m_columns;
    const int y = index / m_columns;
    for (int dy = -1; dy <= 1; ++dy) {
        for (int dx = -1; dx <= 1; ++dx) {
            if (dx == 0 && dy == 0)
                continue;
            const int nx = x + dx;
            const int ny = y + dy;
            if (nx >= 0 && nx < m_columns && ny >= 0 && ny < m_rows)
                result.append(toIndex(nx, ny));
        }
    }
    return result;
}

void BoardModel::placeMines(int safeIndex)
{
    const int total = int(m_cells.size());

    // Forbidden zone: the cell itself and, if there is room, its neighbours -
    // so the first click is guaranteed to open an empty area.
    QVector<bool> forbidden(total, false);
    forbidden[safeIndex] = true;
    const QVector<int> around = neighbours(safeIndex);
    if (total - (around.size() + 1) >= m_mineCount) {
        for (int n : around)
            forbidden[n] = true;
    }

    QVector<int> candidates;
    candidates.reserve(total);
    for (int i = 0; i < total; ++i) {
        if (!forbidden[i])
            candidates.append(i);
    }

    // Partial Fisher-Yates shuffle: the first mineCount candidates become mines.
    auto *rng = QRandomGenerator::global();
    for (int i = 0; i < m_mineCount; ++i) {
        const int j = i + int(rng->bounded(int(candidates.size()) - i));
        std::swap(candidates[i], candidates[j]);
        m_cells[candidates[i]].hasMine = true;
    }

    // Count adjacent mines for every cell.
    for (int i = 0; i < total; ++i) {
        quint8 count = 0;
        for (int n : neighbours(i))
            count += m_cells.at(n).hasMine ? 1 : 0;
        m_cells[i].adjacentMines = count;
    }
    // adjacentMines changes for every cell, but QML does not show it for closed cells;
    // notify up front so delegates get the current values.
    notifyRange(0, total - 1, { AdjacentMinesRole, HasMineRole });
}

// Cascade reveal (flood fill). Implemented as a breadth-first search with a queue
// instead of recursion, so a 99x99 board cannot overflow the stack.
void BoardModel::openArea(int startIndex, int &minChanged, int &maxChanged)
{
    QQueue<int> queue;
    queue.enqueue(startIndex);

    while (!queue.isEmpty()) {
        const int i = queue.dequeue();
        Cell &cell = m_cells[i];
        if (cell.isOpen || cell.hasFlag || cell.hasMine)
            continue;

        cell.isOpen = true;
        ++m_openedCount;
        minChanged = std::min(minChanged, i);
        maxChanged = std::max(maxChanged, i);

        if (cell.adjacentMines == 0) {
            for (int n : neighbours(i)) {
                if (!m_cells.at(n).isOpen)
                    queue.enqueue(n);
            }
        }
    }
}

void BoardModel::explode(int index)
{
    m_cells[index].exploded = true;
    // Reveal all mines except the correctly flagged ones.
    for (Cell &cell : m_cells) {
        if (cell.hasMine && !cell.hasFlag)
            cell.isOpen = true;
    }
    notifyAll();
    setGameState(Lost);
}

void BoardModel::checkWin()
{
    if (m_openedCount != int(m_cells.size()) - m_mineCount)
        return;

    // Win: automatically flag all mines.
    for (Cell &cell : m_cells) {
        if (cell.hasMine)
            cell.hasFlag = true;
    }
    setFlagsPlaced(m_mineCount);
    notifyAll();
    setGameState(Won);
}

void BoardModel::notifyRange(int from, int to, const QList<int> &roles)
{
    if (from > to)
        return;
    emit dataChanged(index(from), index(to), roles);
}

void BoardModel::notifyAll()
{
    notifyRange(0, int(m_cells.size()) - 1, {});
}

void BoardModel::setGameState(GameState state)
{
    if (m_state == state)
        return;
    m_state = state;
    emit gameStateChanged();
}

void BoardModel::setStarted(bool started)
{
    if (m_started == started)
        return;
    m_started = started;
    emit startedChanged();
}

void BoardModel::setFlagsPlaced(int flags)
{
    if (m_flagsPlaced == flags)
        return;
    m_flagsPlaced = flags;
    emit flagsRemainingChanged();
}

void BoardModel::setLastRevealIndex(int index)
{
    if (m_lastRevealIndex == index)
        return;
    m_lastRevealIndex = index;
    emit lastRevealIndexChanged();
}
