#pragma once

#include <QAbstractListModel>
#include <QVector>
#include <QtQml/qqmlregistration.h>

/*!
 * BoardModel - the Minesweeper board model.
 *
 * A rows x columns board is stored as a flat vector; a cell index maps
 * to coordinates as:  index = y * columns + x.
 *
 * QML sees the model as a list (GridView lays it out as a grid),
 * and every cell exposes the roles isOpen / hasMine / hasFlag / adjacentMines / isExploded.
 */
class BoardModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(int rows READ rows NOTIFY dimensionsChanged)
    Q_PROPERTY(int columns READ columns NOTIFY dimensionsChanged)
    Q_PROPERTY(int mineCount READ mineCount NOTIFY dimensionsChanged)
    Q_PROPERTY(int flagsRemaining READ flagsRemaining NOTIFY flagsRemainingChanged)
    Q_PROPERTY(GameState gameState READ gameState NOTIFY gameStateChanged)
    // true after the first cell is revealed (QML starts the timer on it)
    Q_PROPERTY(bool started READ started NOTIFY startedChanged)
    // cell where the last reveal started - used for the "wave" animation
    Q_PROPERTY(int lastRevealIndex READ lastRevealIndex NOTIFY lastRevealIndexChanged)

public:
    enum GameState { Playing, Won, Lost };
    Q_ENUM(GameState)

    enum Roles {
        IsOpenRole = Qt::UserRole + 1,
        HasMineRole,
        HasFlagRole,
        AdjacentMinesRole,
        IsExplodedRole,
    };

    explicit BoardModel(QObject *parent = nullptr);

    // QAbstractListModel
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    int rows() const { return m_rows; }
    int columns() const { return m_columns; }
    int mineCount() const { return m_mineCount; }
    int flagsRemaining() const { return m_mineCount - m_flagsPlaced; }
    GameState gameState() const { return m_state; }
    bool started() const { return m_started; }
    int lastRevealIndex() const { return m_lastRevealIndex; }

    /// Left click: reveal a cell (the first move places the mines).
    Q_INVOKABLE void revealCell(int index);
    /// Right click: place / remove a flag on a closed cell.
    Q_INVOKABLE void toggleFlag(int index);
    /// "Chord": clicking an open number that has the same number of flags around it
    /// reveals all remaining closed neighbours.
    Q_INVOKABLE void chordCell(int index);
    /// New game with the current dimensions.
    Q_INVOKABLE void resetGame();
    /// New game with different dimensions (difficulty level).
    Q_INVOKABLE void newGame(int rows, int columns, int mines);

signals:
    void dimensionsChanged();
    void flagsRemainingChanged();
    void gameStateChanged();
    void startedChanged();
    void lastRevealIndexChanged();

private:
    struct Cell {
        bool hasMine = false;
        bool isOpen = false;
        bool hasFlag = false;
        bool exploded = false;
        quint8 adjacentMines = 0;
    };

    bool isValid(int index) const { return index >= 0 && index < m_cells.size(); }
    int toIndex(int x, int y) const { return y * m_columns + x; }
    QVector<int> neighbours(int index) const;

    void placeMines(int safeIndex);
    void openArea(int startIndex, int &minChanged, int &maxChanged);
    void explode(int index);
    void checkWin();
    void notifyRange(int from, int to, const QList<int> &roles);
    void notifyAll();

    void setGameState(GameState state);
    void setStarted(bool started);
    void setFlagsPlaced(int flags);
    void setLastRevealIndex(int index);

    QVector<Cell> m_cells;
    int m_rows = 10;
    int m_columns = 10;
    int m_mineCount = 15;
    int m_flagsPlaced = 0;
    int m_openedCount = 0;
    int m_lastRevealIndex = -1;
    bool m_started = false;
    GameState m_state = Playing;
};
