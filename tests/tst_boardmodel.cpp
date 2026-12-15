#include <QSignalSpy>
#include <QTest>

#include "boardmodel.h"

class TestBoardModel : public QObject
{
    Q_OBJECT

private:
    static bool cellBool(const BoardModel &m, int i, int role)
    {
        return m.data(m.index(i), role).toBool();
    }
    static int countRole(const BoardModel &m, int role)
    {
        int n = 0;
        for (int i = 0; i < m.rowCount(); ++i)
            n += cellBool(m, i, role) ? 1 : 0;
        return n;
    }
    static int firstWhere(const BoardModel &m, bool mine, bool open)
    {
        for (int i = 0; i < m.rowCount(); ++i) {
            if (cellBool(m, i, BoardModel::HasMineRole) == mine
                && cellBool(m, i, BoardModel::IsOpenRole) == open)
                return i;
        }
        return -1;
    }

private slots:
    void defaults()
    {
        BoardModel m;
        QCOMPARE(m.rows(), 10);
        QCOMPARE(m.columns(), 10);
        QCOMPARE(m.rowCount(), 100);
        QCOMPARE(m.mineCount(), 15);
        QCOMPARE(m.flagsRemaining(), 15);
        QCOMPARE(m.gameState(), BoardModel::Playing);
        QVERIFY(!m.started());
        QCOMPARE(countRole(m, BoardModel::HasMineRole), 0); // no mines yet
    }

    void firstMoveIsSafe()
    {
        for (int round = 0; round < 200; ++round) {
            BoardModel m;
            const int click = round % 100;
            m.revealCell(click);
            QVERIFY(m.started());
            QCOMPARE(countRole(m, BoardModel::HasMineRole), 15);
            QVERIFY(!cellBool(m, click, BoardModel::HasMineRole));
            // neighbours are mine-free too -> the first cell is empty and starts a cascade
            QCOMPARE(m.data(m.index(click), BoardModel::AdjacentMinesRole).toInt(), 0);
            QVERIFY(countRole(m, BoardModel::IsOpenRole) > 1);
            QVERIFY(m.gameState() != BoardModel::Lost);
        }
    }

    void adjacentCountsAreCorrect()
    {
        BoardModel m;
        m.newGame(16, 30, 99);
        m.revealCell(0);
        for (int i = 0; i < m.rowCount(); ++i) {
            const int x = i % 30, y = i / 30;
            int expected = 0;
            for (int dy = -1; dy <= 1; ++dy)
                for (int dx = -1; dx <= 1; ++dx) {
                    const int nx = x + dx, ny = y + dy;
                    if ((dx || dy) && nx >= 0 && nx < 30 && ny >= 0 && ny < 16)
                        expected += cellBool(m, ny * 30 + nx, BoardModel::HasMineRole);
                }
            QCOMPARE(m.data(m.index(i), BoardModel::AdjacentMinesRole).toInt(), expected);
        }
    }

    void floodFillOpensNoMines()
    {
        BoardModel m;
        m.revealCell(55);
        for (int i = 0; i < m.rowCount(); ++i) {
            if (cellBool(m, i, BoardModel::IsOpenRole) && m.gameState() == BoardModel::Playing)
                QVERIFY(!cellBool(m, i, BoardModel::HasMineRole));
        }
    }

    void flagsCounterCanGoNegative()
    {
        BoardModel m;
        m.newGame(5, 5, 1);
        QSignalSpy spy(&m, &BoardModel::flagsRemainingChanged);
        m.toggleFlag(0);
        m.toggleFlag(1);
        m.toggleFlag(2);
        QCOMPARE(m.flagsRemaining(), -2);
        m.toggleFlag(2);
        QCOMPARE(m.flagsRemaining(), -1);
        QCOMPARE(spy.count(), 4);

        // a flag blocks revealing
        m.revealCell(0);
        QVERIFY(!cellBool(m, 0, BoardModel::IsOpenRole));
        QVERIFY(!m.started());
    }

    void losing()
    {
        BoardModel m;
        m.revealCell(0);
        const int mine = firstWhere(m, true, false);
        QVERIFY(mine >= 0);
        m.revealCell(mine);
        QCOMPARE(m.gameState(), BoardModel::Lost);
        QVERIFY(cellBool(m, mine, BoardModel::IsExplodedRole));
        // all mines are revealed
        for (int i = 0; i < m.rowCount(); ++i)
            if (cellBool(m, i, BoardModel::HasMineRole))
                QVERIFY(cellBool(m, i, BoardModel::IsOpenRole));

        // further clicks are ignored
        const int closed = firstWhere(m, false, false);
        if (closed >= 0) {
            m.revealCell(closed);
            m.toggleFlag(closed);
            QVERIFY(!cellBool(m, closed, BoardModel::IsOpenRole));
            QVERIFY(!cellBool(m, closed, BoardModel::HasFlagRole));
        }
    }

    void winning()
    {
        BoardModel m;
        m.newGame(16, 16, 40);
        m.revealCell(100);
        for (int i = 0; i < m.rowCount() && m.gameState() == BoardModel::Playing; ++i) {
            if (!cellBool(m, i, BoardModel::HasMineRole))
                m.revealCell(i);
        }
        QCOMPARE(m.gameState(), BoardModel::Won);
        QCOMPARE(m.flagsRemaining(), 0);
    }

    void chord()
    {
        BoardModel m;
        m.revealCell(0);
        // find an open number and flag the mines around it
        for (int i = 0; i < m.rowCount(); ++i) {
            const int adj = m.data(m.index(i), BoardModel::AdjacentMinesRole).toInt();
            if (!cellBool(m, i, BoardModel::IsOpenRole) || adj == 0)
                continue;
            const int x = i % 10, y = i / 10;
            for (int dy = -1; dy <= 1; ++dy)
                for (int dx = -1; dx <= 1; ++dx) {
                    const int nx = x + dx, ny = y + dy;
                    if (nx < 0 || nx >= 10 || ny < 0 || ny >= 10)
                        continue;
                    const int n = ny * 10 + nx;
                    if (cellBool(m, n, BoardModel::HasMineRole) && !cellBool(m, n, BoardModel::HasFlagRole))
                        m.toggleFlag(n);
                }
            m.chordCell(i);
            QVERIFY(m.gameState() != BoardModel::Lost);
            // all unflagged neighbours are open
            for (int dy = -1; dy <= 1; ++dy)
                for (int dx = -1; dx <= 1; ++dx) {
                    const int nx = x + dx, ny = y + dy;
                    if (nx < 0 || nx >= 10 || ny < 0 || ny >= 10)
                        continue;
                    const int n = ny * 10 + nx;
                    if (!cellBool(m, n, BoardModel::HasFlagRole) && m.gameState() == BoardModel::Playing)
                        QVERIFY(cellBool(m, n, BoardModel::IsOpenRole));
                }
            return;
        }
    }

    void resetAndResize()
    {
        BoardModel m;
        m.revealCell(0);
        m.toggleFlag(99);
        m.resetGame();
        QVERIFY(!m.started());
        QCOMPARE(m.flagsRemaining(), 15);
        QCOMPARE(countRole(m, BoardModel::IsOpenRole), 0);
        QCOMPARE(countRole(m, BoardModel::HasMineRole), 0);

        QSignalSpy dims(&m, &BoardModel::dimensionsChanged);
        m.newGame(16, 30, 99);
        QCOMPARE(dims.count(), 1);
        QCOMPARE(m.rowCount(), 480);
        QCOMPARE(m.flagsRemaining(), 99);
    }
};

QTEST_GUILESS_MAIN(TestBoardModel)
#include "tst_boardmodel.moc"
